import 'models.dart';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime dayInMonth(int year, int month, int day) {
  final last = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, day > last ? last : day);
}

int balanceOf(Account a, Iterable<Txn> txns, {DateTime? upTo}) {
  var total = a.opening;
  for (final t in txns) {
    if (upTo != null && dateOnly(t.date).isAfter(upTo)) continue;
    if (t.accountId == a.id) total += t.kind == TxnKind.income ? t.amount : -t.amount;
    if (t.kind == TxnKind.transfer && t.toAccountId == a.id) total += t.amount;
  }
  return total;
}

int balanceNow(Account a, Iterable<Txn> txns) => balanceOf(a, txns, upTo: dateOnly(DateTime.now()));

Iterable<Txn> between(Iterable<Txn> txns, DateTime from, DateTime to) =>
    txns.where((t) => !dateOnly(t.date).isBefore(from) && !dateOnly(t.date).isAfter(to));

Iterable<Txn> inMonth(Iterable<Txn> txns, DateTime month) =>
    txns.where((t) => t.date.year == month.year && t.date.month == month.month);

int sumOf(Iterable<Txn> txns, TxnKind kind) => txns.where((t) => t.kind == kind).fold(0, (s, t) => s + t.amount);

Map<String, int> byCategory(Iterable<Txn> txns, [TxnKind kind = TxnKind.expense]) {
  final out = <String, int>{};
  for (final t in txns.where((t) => t.kind == kind)) {
    out[t.category] = (out[t.category] ?? 0) + t.amount;
  }
  final sorted = out.entries.toList()..sort((a, b) => b.value - a.value);
  return Map.fromEntries(sorted);
}

class CardStatus {
  const CardStatus(this.outstanding, this.billed, this.unbilled, this.statementDate, this.dueDate, {this.paidSince = 0, this.confirmed = false});
  final int outstanding, billed, unbilled, paidSince;
  final bool confirmed;
  final DateTime statementDate, dueDate;
}

CardStatus cardStatus(Account card, Iterable<Txn> txns, DateTime today) {
  var statement = dayInMonth(today.year, today.month, card.statementDay);
  if (statement.isAfter(dateOnly(today))) statement = dayInMonth(today.year, today.month - 1, card.statementDay);
  DateTime dueAfter(DateTime billed) {
    final same = dayInMonth(billed.year, billed.month, card.dueDay);
    return same.isAfter(billed) ? same : dayInMonth(billed.year, billed.month + 1, card.dueDay);
  }

  var due = dueAfter(statement);
  final outstanding = -balanceOf(card, txns, upTo: dateOnly(today));
  final payments = txns
      .where((t) => !dateOnly(t.date).isBefore(statement) && !dateOnly(t.date).isAfter(dateOnly(today)))
      .where((t) => (t.kind == TxnKind.transfer && t.toAccountId == card.id) || (t.kind == TxnKind.income && t.accountId == card.id));
  final paidSince = payments.fold(0, (s, t) => s + t.amount);
  final paidAfter = payments.where((t) => dateOnly(t.date).isAfter(statement)).fold(0, (s, t) => s + t.amount);
  final owedAtStatement = -balanceOf(card, txns, upTo: statement) - paidAfter;
  final confirmed = card.dueFor == statement && card.dueAmount != null;
  final owed = confirmed ? card.dueAmount! - paidSince : owedAtStatement;
  final billed = owed > 0 ? owed : 0;
  final marked = card.paidStatement != null && !card.paidStatement!.isBefore(statement);
  final previous = dayInMonth(statement.year, statement.month - 1, card.statementDay);
  final since = txns
      .where((t) => !dateOnly(t.date).isBefore(previous) && !dateOnly(t.date).isAfter(dateOnly(today)))
      .where((t) => (t.kind == TxnKind.transfer && t.toAccountId == card.id) || (t.kind == TxnKind.income && t.accountId == card.id));
  final paidFromPrevious = since.fold(0, (s, t) => s + t.amount);
  final paidSincePrevious = since.where((t) => dateOnly(t.date).isAfter(previous)).fold(0, (s, t) => s + t.amount);
  final used = txns.any((t) => (t.accountId == card.id || t.toAccountId == card.id) && !dateOnly(t.date).isAfter(previous));
  final carried = card.paidStatement != null && !card.paidStatement!.isBefore(previous)
      ? 0
      : card.dueFor == previous && card.dueAmount != null
          ? card.dueAmount! - paidFromPrevious
          : used
              ? -balanceOf(card, txns, upTo: previous) - paidSincePrevious
              : 0;
  if (billed > 0 && carried > 0 && dueAfter(previous).isBefore(dateOnly(today))) due = dueAfter(previous);
  return CardStatus(outstanding, marked ? 0 : billed, outstanding - billed, statement, due, paidSince: paidSince, confirmed: confirmed);
}

DateTime nextDue(Bill b) => dayInMonth(b.due.year, b.due.month + b.everyMonths, b.anchorDay);

({DateTime from, DateTime to}) budgetWindow(Budget b, DateTime today) {
  final start = dateOnly(b.start), now = dateOnly(today);
  if (b.period == Period.once) return (from: start, to: b.end == null ? DateTime(9999) : dateOnly(b.end!));
  if (b.period == Period.day || b.period == Period.week) {
    final length = b.every * (b.period == Period.week ? 7 : 1);
    final passed = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    final skip = passed < 0 ? 0 : passed ~/ length * length;
    return (from: DateTime(start.year, start.month, start.day + skip), to: DateTime(start.year, start.month, start.day + skip + length - 1));
  }
  final length = b.every * (b.period == Period.year ? 12 : 1);
  DateTime at(int k) => dayInMonth(start.year, start.month + k * length, start.day);
  var k = ((now.year - start.year) * 12 + now.month - start.month) ~/ length;
  if (k > 0 && at(k).isAfter(now)) k--;
  if (k < 0) k = 0;
  final next = at(k + 1);
  return (from: at(k), to: DateTime(next.year, next.month, next.day - 1));
}

bool budgetCounts(Budget b, Txn t) =>
    t.kind == TxnKind.expense && (b.accounts.isEmpty || b.accounts.contains(t.accountId)) && (b.categories.isEmpty || b.categories.contains(t.category) || b.categories.contains('${t.category}/${t.sub}'));

int budgetSpent(Budget b, Iterable<Txn> txns, DateTime today) {
  final window = budgetWindow(b, today);
  return sumOf(between(txns, window.from, window.to).where((t) => budgetCounts(b, t)), TxnKind.expense);
}

List<({DateTime from, DateTime to})> budgetPeriods(Budget b, DateTime today) {
  final out = [budgetWindow(b, b.start)];
  while (b.period != Period.once) {
    final next = DateTime(out.last.to.year, out.last.to.month, out.last.to.day + 1);
    if (next.isAfter(today)) break;
    out.add(budgetWindow(b, next));
  }
  return out;
}

({List<DateTime> days, List<int> values, int actual, bool monthly}) budgetSeries(Iterable<Txn> counted, ({DateTime from, DateTime to}) window, DateTime today) {
  final end = window.to.year == 9999 ? today : window.to;
  final days = <DateTime>[], values = <int>[];
  int length(DateTime from, DateTime to) => to.difference(from).inHours ~/ 24 + 1;
  final monthly = length(window.from, end) > 92;
  if (window.from.isAfter(today)) return (days: days, values: values, actual: 0, monthly: monthly);
  final perDay = <DateTime, int>{};
  for (final t in between(counted, window.from, window.to)) {
    perDay[dateOnly(t.date)] = (perDay[dateOnly(t.date)] ?? 0) + t.amount;
  }
  final now = end.isBefore(today) ? end : today;
  var total = 0, spent = 0, actual = 0;
  for (var d = window.from; !d.isAfter(end); d = DateTime(d.year, d.month, d.day + 1)) {
    total += perDay[d] ?? 0;
    if (d == now) spent = total;
    if (monthly && d.day != DateTime(d.year, d.month + 1, 0).day && d != end && d != now) continue;
    days.add(d);
    if (d.isAfter(now)) {
      values.add(total + spent * (length(now, d) - 1) ~/ length(window.from, now));
    } else {
      values.add(total);
      actual++;
    }
  }
  return (days: days, values: values, actual: actual, monthly: monthly);
}

List<(DateTime, int)> balanceSeries(Iterable<Account> accounts, List<Txn> newestFirst, DateTime from, DateTime to, {bool monthly = false}) {
  final ids = {for (final a in accounts) a.id};
  var total = accounts.fold(0, (s, a) => s + a.opening);
  var next = newestFirst.length - 1;
  final out = <(DateTime, int)>[];
  for (var d = from; !d.isAfter(to); d = DateTime(d.year, d.month, d.day + 1)) {
    for (; next >= 0 && !dateOnly(newestFirst[next].date).isAfter(d); next--) {
      final t = newestFirst[next];
      if (ids.contains(t.accountId)) total += t.kind == TxnKind.income ? t.amount : -t.amount;
      if (t.kind == TxnKind.transfer && ids.contains(t.toAccountId)) total += t.amount;
    }
    if (!monthly || d.day == DateTime(d.year, d.month + 1, 0).day || d == to) out.add((d, total));
  }
  return out;
}
