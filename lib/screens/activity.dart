import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../period.dart';
import '../ui.dart';
import 'add.dart';
import 'home.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, this.search = false, this.category});
  final bool search;
  final String? category;
  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  var _range = Range.month;
  var _at = dateOnly(DateTime.now());
  var _source = 0;
  late String? _category = widget.category;
  var _query = '';

  void _go(Range range, DateTime at) {
    final today = dateOnly(DateTime.now());
    setState(() {
      _range = range;
      _at = range != Range.day && Span.of(range, 0, at, at).contains(today) ? today : at;
    });
  }

  void _step(int by) => _go(_range, switch (_range) {
        Range.day => addDays(_at, by),
        Range.week => addDays(_at, 7 * by),
        Range.year => DateTime(_at.year + by),
        _ => DateTime(_at.year, _at.month + by),
      });

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final query = _query.trim().toLowerCase();
    final today = dateOnly(DateTime.now());
    final all = store.txns;
    final newest = all.isEmpty || all.first.date.isBefore(today) ? today : dateOnly(all.first.date);
    final span = _range == Range.all ? Span(Range.all, all.isEmpty ? today : dateOnly(all.last.date), newest) : Span.of(_range, 0, _at, _at);
    final matching = all.where((t) {
      final account = store.account(t.accountId);
      if (_source != 0 && (account == null || isCard(account) != (_source == 2))) return false;
      if (_category != null && t.category != _category) return false;
      return query.isEmpty || '${t.category} ${t.sub} ${t.note} ${account?.label}'.toLowerCase().contains(query);
    }).toList();
    final shown = query.isNotEmpty ? matching : matching.where((t) => span.contains(t.date)).toList();
    final byMonth = query.isEmpty && (_range == Range.year || _range == Range.all);
    final groups = <DateTime, List<Txn>>{};
    for (final t in shown) {
      (groups[byMonth ? DateTime(t.date.year, t.date.month) : dateOnly(t.date)] ??= []).add(t);
    }
    final rows = [for (final e in groups.entries) ...<Object>[e.key, ...e.value]];
    final names = {for (final t in all) if (t.kind != TxnKind.transfer) t.category}.toList()..sort();
    String heading(DateTime d) => byMonth ? '${monthNames[d.month - 1]} ${d.year}' : (d == today ? 'Today' : dayText(d));

    final children = <Widget>[
      Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Chips(const ['All', 'Bank', 'Card'], selected: {_source}, onPick: (i) => setState(() => _source = i)),
        PopupMenuButton<String>(
          tooltip: 'Filter by category',
          onSelected: (v) => setState(() => _category = v.isEmpty ? null : v),
          itemBuilder: (_) => [const PopupMenuItem(value: '', child: Text('All categories')), for (final n in names) PopupMenuItem(value: n, child: Text(n))],
          child: Chip(label: Text('${_category ?? 'Category'} ▾'), shape: const StadiumBorder()),
        ),
      ]),
      if (rows.isEmpty) Padding(padding: const EdgeInsets.all(32), child: Text('No entries', textAlign: TextAlign.center, style: TextStyle(color: s.mute))),
      for (final row in rows.take(400))
        if (row is DateTime)
          Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 8),
            child: Text('${heading(row)} · ${money(-sumOf(groups[row]!, TxnKind.expense))}', style: const TextStyle(fontWeight: FontWeight.w600)),
          )
        else
          txnItem(context, row as Txn, boxed: true, onTap: () => addEntry(context, existing: row)),
      if (rows.length > 400) Padding(padding: const EdgeInsets.all(16), child: Text('Pick a shorter period or filter to see more.', textAlign: TextAlign.center, style: TextStyle(color: s.mute))),
    ];

    if (widget.search) {
      return Sheet(title: 'Search', children: [
        TextField(autofocus: true, onChanged: (v) => setState(() => _query = v), decoration: const InputDecoration(hintText: 'Search by note or category', prefixIcon: Icon(Icons.search_rounded))),
        const SizedBox(height: 12),
        ...children,
      ]);
    }

    final spent = sumOf(shown, TxnKind.expense);
    final muted = TextStyle(fontSize: 12, color: s.heroMute);
    var compare = '';
    if (_range != Range.all) {
      final end = addDays(span.start, -1);
      final before = Span.of(_range, 0, end, end);
      final then = sumOf(matching.where((t) => before.contains(t.date)), TxnKind.expense);
      final name = _range == Range.month ? monthNames[before.start.month - 1] : 'the ${_range.name} before';
      if (then != 0) compare = ' · ${money((spent - then).abs())} ${spent > then ? 'more' : 'less'} than $name';
    }
    final pushed = Navigator.canPop(context);

    return HeroPage(
      bottom: pushed ? SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(48, 6, 48, 10), child: BigButton('Add spend', onTap: () => addEntry(context)))) : null,
      header: [
        Row(children: [
          if (pushed) IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
          const Expanded(child: Text('Activity', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
          for (final (range, short, long) in const [(Range.day, 'D', 'Day'), (Range.week, 'W', 'Week'), (Range.month, 'M', 'Month'), (Range.year, 'Y', 'Year'), (Range.all, 'All', 'All time')])
            Semantics(
              button: true,
              selected: _range == range,
              label: long,
              excludeSemantics: true,
              onTap: () => _go(range, _at),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _go(range, _at),
                child: Container(
                  width: 36,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: _range == range ? s.b : null, borderRadius: BorderRadius.circular(16)),
                  child: Text(short, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _range == range ? onTint : s.heroMute)),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          if (_range != Range.all) IconButton(tooltip: 'Earlier', onPressed: () => _step(-1), icon: const Icon(Icons.chevron_left_rounded)),
          Expanded(child: Text(span.label, textAlign: TextAlign.center, style: muted)),
          if (_range != Range.all) IconButton(tooltip: 'Later', onPressed: () => _step(1), icon: const Icon(Icons.chevron_right_rounded)),
        ]),
        FittedBox(fit: BoxFit.scaleDown, child: Text(money(spent), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700))),
        Text('In ${money(sumOf(shown, TxnKind.income))}$compare', textAlign: TextAlign.center, style: muted),
        const SizedBox(height: 16),
        _chart(context, span, matching),
      ],
      children: children,
    );
  }

  Widget _chart(BuildContext context, Span span, List<Txn> txns) {
    final s = context.skin;
    final buckets = bucketsOf(span);
    final values = [for (final b in buckets) sumOf(txns.where((t) => b.contains(t.date)), TxnKind.expense)];
    final most = values.fold(1, (m, v) => v > m ? v : m);
    final marked = _range == Range.day ? _at : dateOnly(DateTime.now());
    String short(Span b) => switch (b.range) { Range.day => shortDate(b.start), Range.month => '${monthNames[b.start.month - 1].substring(0, 3)} ${b.start.year}', _ => '${b.start.year}' };
    return Column(children: [
      SizedBox(
        height: 100,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, b) in buckets.indexed)
            Expanded(
              child: Semantics(
                button: true,
                label: '${short(b)} ${money(values[i])}',
                onTap: () => _go(b.range, b.start),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _go(b.range, b.start),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: 4 + 96 * values[i] / most,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      constraints: const BoxConstraints(maxWidth: 22),
                      decoration: BoxDecoration(color: b.contains(marked) ? s.b : s.onHero.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        for (final b in [buckets.first, buckets.last]) Text(short(b), style: TextStyle(fontSize: 10, color: s.heroMute)),
      ]),
    ]);
  }
}
