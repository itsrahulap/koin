import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../period.dart';
import '../ui.dart';
import 'add.dart';
import 'home.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});
  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  var _range = Range.month;
  var _offset = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final today = dateOnly(DateTime.now());
    final first = store.txns.isEmpty ? today : dateOnly(store.txns.last.date);
    final span = Span.of(_range, _offset, today, first);
    final spends = _range == Range.all ? store.txns.where((t) => t.kind == TxnKind.expense).toList() : spendsIn(store, span.start, span.last);
    final parts = byCategory(spends);
    final total = sumOf(spends, TxnKind.expense);
    final label = switch (_range) {
      Range.all => 'All time',
      Range.week => '${shortDate(span.start)} – ${shortDate(span.last)}',
      Range.year => '${span.start.year}',
      _ => '${monthNames[span.start.month - 1]} ${span.start.year}',
    };

    var headline = 'You spent ${money(total)} in all.';
    if (_range != Range.all) {
      final before = Span.of(_range, _offset - 1, today, first);
      final upTo = span.contains(today) ? DateTime(before.start.year, before.start.month, before.start.day + today.difference(span.start).inHours ~/ 24) : before.last;
      final then = sumOf(spendsIn(store, before.start, upTo.isAfter(before.last) ? before.last : upTo), TxnKind.expense);
      final name = _range == Range.month ? monthNames[before.start.month - 1] : 'the ${_range.name} before';
      headline = then == 0 ? 'You spent ${money(total)}.' : 'You spent ${money((total - then).abs())} ${total > then ? 'more' : 'less'} than ${span.contains(today) ? 'by this time ' : ''}in $name.';
    }
    if (parts.isNotEmpty) headline += ' Mostly ${parts.keys.take(2).join(' and ')}.';

    final days = <DateTime, int>{};
    final counts = <String, int>{};
    for (final t in spends) {
      days[dateOnly(t.date)] = (days[dateOnly(t.date)] ?? 0) + t.amount;
      counts[t.category] = (counts[t.category] ?? 0) + 1;
    }
    final biggest = days.entries.fold<MapEntry<DateTime, int>?>(null, (m, e) => m == null || e.value > m.value ? e : m);
    final often = counts.entries.fold<MapEntry<String, int>?>(null, (m, e) => m == null || e.value > m.value ? e : m);
    final running = _range != Range.all && span.contains(today);
    final passed = running ? today.difference(span.start).inHours ~/ 24 + 1 : 0;
    final length = running ? span.last.difference(span.start).inHours ~/ 24 + 1 : 0;
    final steady = spends.where((t) => !t.id.startsWith('bill|') && !t.id.startsWith('rec|') && t.amount * 4 <= total).fold(0, (a, t) => a + t.amount);
    final pace = running && passed >= (_range == Range.week ? 3 : 7) && steady > 0 ? (total + steady ~/ passed * (length - passed)) ~/ 100 * 100 : 0;
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    Widget story(Color color, String title, String main, String foot, {Widget? extra, Color? ink}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(22)),
            child: DefaultTextStyle.merge(
              style: TextStyle(color: ink ?? onTint),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (title.isNotEmpty) Text(title, style: const TextStyle(fontSize: 12)),
                Text(main, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                if (foot.isNotEmpty) Text(foot, style: const TextStyle(fontSize: 12)),
                if (extra != null) ...[const SizedBox(height: 12), extra],
              ]),
            ),
          ),
        );

    final most = parts.values.fold(1, (m, v) => v > m ? v : m);
    final ranked = parts.entries.toList();
    const ranges = [Range.week, Range.month, Range.year, Range.all];

    return Sheet(title: 'Insights', children: [
      Segments(const ['Week', 'Month', 'Year', 'All'], selected: ranges.indexOf(_range), onPick: (i) => setState(() {
        _range = ranges[i];
        _offset = 0;
      })),
      if (_range == Range.all)
        Padding(padding: const EdgeInsets.all(12), child: Text(label, textAlign: TextAlign.center))
      else
        Row(children: [
          IconButton(tooltip: 'Earlier', onPressed: () => setState(() => _offset--), icon: const Icon(Icons.chevron_left_rounded)),
          Expanded(child: Text(label, textAlign: TextAlign.center)),
          IconButton(tooltip: 'Later', onPressed: _offset < 0 ? () => setState(() => _offset++) : null, icon: const Icon(Icons.chevron_right_rounded)),
        ]),
      if (parts.isEmpty)
        Text('Nothing spent in this period.', style: TextStyle(color: s.mute))
      else ...[
        story(s.hero, '', headline, '', ink: s.onHero),
        if (biggest != null)
          story(s.d, 'Biggest day', '${weekdays[biggest.key.weekday - 1]} ${biggest.key.day} · ${money(biggest.value)}', '',
              extra: SizedBox(
                height: 40,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, spacing: 2, children: [
                  for (final e in around(days.entries.toList()..sort((a, b) => a.key.compareTo(b.key)), biggest.key))
                    Expanded(child: Container(height: 4 + 36 * e.value / biggest.value, decoration: BoxDecoration(color: e.key == biggest.key ? onTint : onTint.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(3)))),
                ]),
              )),
        if (often != null) story(s.a, 'Most often', '${often.key}, ${often.value} ${often.value == 1 ? 'time' : 'times'}', '${money(parts[often.key]! ~/ often.value ~/ 100 * 100)} on average'),
        if (pace > 0) story(s.b, 'At this pace', '${money(pace)} by ${shortDate(span.last)}', '', extra: Meter(pace == 0 ? 0 : total / pace, color: onTint, track: onTint.withValues(alpha: 0.15))),
        const Heading('Where it went'),
        for (final (i, e) in ranked.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Press((onPress) => ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Material(
                    color: s.soft,
                    child: InkWell(
                      onTap: () => push(context, CategoryDetailScreen(e.key, span: span)),
                      onHighlightChanged: onPress,
                      child: Stack(children: [
                        Positioned.fill(child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: (e.value / most).clamp(0.02, 1.0), child: ColoredBox(color: s.tints[i % 4].withValues(alpha: s.dark ? 0.3 : 0.7)))),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text('${total == 0 ? 0 : e.value * 100 ~/ total}% · tap for details', style: TextStyle(fontSize: 11, color: s.ink)),
                              ]),
                            ),
                            Text(money(e.value), style: const TextStyle(fontWeight: FontWeight.w800)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                )),
          ),
      ],
    ]);
  }
}

class CategoryDetailScreen extends StatefulWidget {
  const CategoryDetailScreen(this.name, {super.key, this.span});
  final String name;
  final Span? span;
  @override
  State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  var _view = 0;
  int? _pick;
  var _limit = 400;

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final name = widget.name;
    final today = dateOnly(DateTime.now());
    final period = widget.span ?? Span.of(Range.month, 0, today, today);
    final mine = store.txns.where((t) => t.kind == TxnKind.expense && t.category == name).toList();
    final spends = period.range == Range.all ? mine : mine.where((t) => period.contains(t.date)).toList();
    final subs = <String, int>{};
    for (final t in spends) {
      final key = t.sub.isEmpty ? 'No subcategory' : t.sub;
      subs[key] = (subs[key] ?? 0) + t.amount;
    }
    final current = period.range == Range.month && period.contains(today);
    final budget = current ? store.budgets.where((b) => b.categories.length == 1 && b.categories.first == name).firstOrNull : null;

    final oldest = mine.isEmpty ? today : mine.last.date;
    final since = (today.year - oldest.year) * 12 + today.month - oldest.month + 1;
    final yearly = _view == 2 && since > 12;
    final count = switch (_view) { 0 => 6, 1 => today.month, _ => yearly ? today.year - oldest.year + 1 : since.clamp(1, 12) };
    final buckets = [
      for (var i = count - 1; i >= 0; i--)
        yearly ? Span.of(Range.year, -i, today, today) : Span.of(Range.month, -i, today, today),
    ];
    final values = [for (final b in buckets) mine.where((t) => b.contains(t.date)).fold(0, (a, t) => a + t.amount)];
    final shown = mine.where((t) => !dateOnly(t.date).isBefore(buckets.first.start) && !dateOnly(t.date).isAfter(buckets.last.last)).length;
    final from = period.range == Range.month ? buckets.indexWhere((b) => b.contains(period.start)) : -1;
    final picked = _pick ?? (from < 0 ? count - 1 : from);
    final listed = mine.where((t) => buckets[picked].contains(t.date)).toList();
    var high = 0;
    for (var i = 1; i < values.length; i++) {
      if (values[i] > values[high]) high = i;
    }
    String named(Span b) => yearly ? '${b.start.year}' : monthNames[b.start.month - 1];
    String short(Span b) => yearly ? '${b.start.year}' : monthNames[b.start.month - 1].substring(0, count > 8 ? 1 : 3);
    final change = picked == 0 ? '' : ' · ${values[picked] == values[picked - 1] ? 'same as' : (values[picked] < values[picked - 1] ? 'less than' : 'more than')} ${named(buckets[picked - 1])}';

    Widget fact(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: 12, color: s.mute)),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ]),
        );
    Widget line(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            Expanded(child: Text(label, style: TextStyle(color: s.mute))),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        );

    return Sheet(
      title: name,
      bottom: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton('Add spend', onTap: () => addEntry(context, category: name))),
      children: [
        Text(period.label, style: TextStyle(color: s.mute)),
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              fact('Spent', money(spends.fold(0, (a, t) => a + t.amount))),
              for (final e in subs.entries) fact(e.key, money(e.value)),
              if (budget != null) fact('Budget left', money(budget.limit - budgetSpent(budget, store.txns, today))),
            ]),
          ),
          Container(
            width: 130,
            height: 130,
            decoration: BoxDecoration(shape: BoxShape.circle, color: s.a),
            child: Icon(categoryNamed(name, TxnKind.expense).iconFor(''), size: 56, color: onTint),
          ),
        ]),
        const Heading('Compare months'),
        Text('${named(buckets[picked])} · ${money(values[picked])}$change', style: TextStyle(fontSize: 12, color: s.mute)),
        const SizedBox(height: 12),
        Bars([for (final (i, b) in buckets.indexed) (short(b), values[i])], selected: picked, onPick: (i) => setState(() => _pick = i)),
        const SizedBox(height: 12),
        Chips(const ['6 months', 'Year', 'All'], selected: {_view}, onPick: (i) => setState(() {
              _view = i;
              _pick = null;
            })),
        const SizedBox(height: 8),
        line(yearly ? 'Average year' : 'Average month', money(values.fold(0, (a, v) => a + v) ~/ math.max(1, buckets.where((b) => store.txns.isNotEmpty && !b.last.isBefore(dateOnly(store.txns.last.date))).length) ~/ 100 * 100)),
        line('Highest', values[high] == 0 ? '–' : '${named(buckets[high])} · ${money(values[high])}'),
        line('Entries', '$shown'),
        Heading('Transactions · ${named(buckets[picked])}', more: listed.isEmpty ? null : '${listed.length}'),
        if (listed.isEmpty) Text('No transactions in ${named(buckets[picked])}.', style: TextStyle(color: s.mute)),
        for (final (i, t) in listed.take(_limit).indexed) ...[
          if (i == 0 || dateOnly(t.date) != dateOnly(listed[i - 1].date))
            Padding(padding: const EdgeInsets.only(top: 8, bottom: 8), child: Text(dateOnly(t.date) == today ? 'Today' : dayText(t.date), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: s.mute))),
          txnItem(context, t, boxed: true, onTap: () => addEntry(context, existing: t)),
        ],
        if (listed.length > _limit) TextButton(onPressed: () => setState(() => _limit += 400), child: const Text('Show more')),
      ],
    );
  }
}

List<MapEntry<DateTime, int>> around(List<MapEntry<DateTime, int>> days, DateTime key) {
  final start = math.max(0, math.min(days.indexWhere((e) => e.key == key), days.length - 31));
  return days.sublist(start, math.min(start + 31, days.length));
}
