import 'ledger.dart';
import 'models.dart';

const monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

enum Range { day, week, month, year, all, custom }

String dayText(DateTime d) => '${monthNames[d.month - 1].substring(0, 3)} ${d.day}, ${d.year}';

DateTime addDays(DateTime d, int by) => DateTime(d.year, d.month, d.day + by);

class Span {
  const Span(this.range, this.start, this.last);
  final Range range;
  final DateTime start, last;

  factory Span.of(Range range, int offset, DateTime today, DateTime first) {
    final t = dateOnly(today);
    switch (range) {
      case Range.day:
        return Span(range, addDays(t, offset), addDays(t, offset));
      case Range.week:
        final sunday = addDays(t, -(t.weekday % 7) + 7 * offset);
        return Span(range, sunday, addDays(sunday, 6));
      case Range.month || Range.custom:
        return Span(Range.month, DateTime(t.year, t.month + offset), DateTime(t.year, t.month + offset + 1, 0));
      case Range.year:
        return Span(range, DateTime(t.year + offset), DateTime(t.year + offset, 12, 31));
      case Range.all:
        return Span(range, first, t);
    }
  }

  String get label {
    String long(DateTime d) => '${monthNames[d.month - 1]} ${d.day}';
    return switch (range) {
      Range.day => '${long(start)}, ${start.year}',
      Range.week => start.month == last.month ? '${long(start)} - ${last.day}, ${last.year}' : '${long(start)} - ${long(last)}, ${last.year}',
      Range.month => '${monthNames[start.month - 1]} ${start.year}',
      Range.year => '${start.year}',
      Range.all => 'All time',
      Range.custom => start == last ? dayText(start) : '${dayText(start)} - ${dayText(last)}',
    };
  }

  bool contains(DateTime d) => !dateOnly(d).isBefore(start) && !dateOnly(d).isAfter(last);
}

List<Span> bucketsOf(Span span) {
  List<Span> of(Range range, DateTime from, DateTime to) {
    final out = <Span>[];
    for (var d = from; !d.isAfter(to); d = addDays(out.last.last, 1)) {
      out.add(Span.of(range, 0, d, d));
    }
    return out;
  }

  final start = span.start, last = span.last;
  return switch (span.range) {
    Range.day => of(Range.day, Span.of(Range.week, 0, start, start).start, Span.of(Range.week, 0, start, start).last),
    Range.year => of(Range.month, start, last),
    Range.all => of((last.year - start.year) * 12 + last.month - start.month < 24 ? Range.month : Range.year, start, last),
    _ => of(Range.day, start, last),
  };
}

class PeriodState {
  PeriodState([this.range = Range.month]);
  Range range;
  var offset = 0;
  Span? custom;
  Span span(List<Txn> txns) => custom ?? Span.of(range, offset, DateTime.now(), txns.isEmpty ? dateOnly(DateTime.now()) : dateOnly(txns.last.date));
  bool get canStep => custom == null && range != Range.all;
}

class TxFilter {
  const TxFilter({this.kinds = const {}, this.accounts = const {}, this.categories = const {}});
  final Set<TxnKind> kinds;
  final Set<String> accounts, categories;
  bool matches(Txn t) =>
      (kinds.isEmpty || kinds.contains(t.kind)) &&
      (accounts.isEmpty || accounts.contains(t.accountId) || accounts.contains(t.toAccountId)) &&
      (categories.isEmpty || (t.kind != TxnKind.transfer && categories.contains(t.category)));
}
