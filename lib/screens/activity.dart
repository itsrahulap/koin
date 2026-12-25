import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../period.dart';
import '../ui.dart';
import 'add.dart';
import 'home.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, this.search = false, this.category, this.account, this.span});
  final bool search;
  final String? category, account;
  final Span? span;
  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  late var _range = widget.category == null && widget.account == null ? Range.month : Range.all;
  var _at = dateOnly(DateTime.now());
  var _income = false;
  var _anyTime = false;
  var _limit = 400;
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _go(Range range, DateTime at) {
    final today = dateOnly(DateTime.now());
    setState(() {
      _range = range;
      _limit = 400;
      _at = range != Range.day && Span.of(range, 0, at, at).contains(today) ? today : at;
    });
  }

  void _step(int by) => _go(_range, switch (_range) {
        Range.day => addDays(_at, by),
        Range.week => addDays(_at, 7 * by),
        Range.year => DateTime(_at.year + by),
        _ => DateTime(_at.year, _at.month + by),
      });

  void _remember() {
    final store = context.store, word = _field.text.trim().toLowerCase();
    if (word.isEmpty || store.searches.firstOrNull == word) return;
    guard(context, () => store.saveSearches([word, ...store.searches.where((w) => w != word)].take(6).toList()));
  }

  List<Widget> _rows(List<Txn> shown, {bool byMonth = false}) {
    final s = context.skin, today = dateOnly(DateTime.now());
    final groups = <DateTime, List<Txn>>{};
    for (final t in shown) {
      (groups[byMonth ? DateTime(t.date.year, t.date.month) : dateOnly(t.date)] ??= []).add(t);
    }
    final rows = [for (final e in groups.entries) ...<Object>[e.key, ...e.value]];
    String heading(DateTime d) => byMonth ? '${monthNames[d.month - 1]} ${d.year}' : (d == today ? 'Today' : dayText(d));
    return [
      if (rows.isEmpty) Padding(padding: const EdgeInsets.all(32), child: Text('No entries', textAlign: TextAlign.center, style: TextStyle(color: s.mute))),
      for (final row in rows.take(_limit))
        if (row is DateTime)
          Padding(padding: const EdgeInsets.only(top: 18, bottom: 8), child: Text(heading(row), style: const TextStyle(fontWeight: FontWeight.w700)))
        else
          txnItem(context, row as Txn, boxed: true, onTap: () {
            if (widget.search) _remember();
            addEntry(context, existing: row);
          }),
      if (rows.length > _limit) TextButton(onPressed: () => setState(() => _limit += 400), child: const Text('Show more')),
    ];
  }

  Iterable<Txn> _scoped(Iterable<Txn> txns) => txns.where((t) => (widget.category == null || (t.kind != TxnKind.transfer && t.category == widget.category)) && (widget.account == null || t.accountId == widget.account || t.toAccountId == widget.account));

  Widget _searchPage() {
    final s = context.skin, store = context.store;
    final query = _field.text.trim().toLowerCase();
    final span = _anyTime ? null : widget.span;
    final period = span?.label ?? 'All time';
    final number = query.replaceAll(RegExp(r'[,₹\s]'), '');
    bool matches(Txn t) =>
        '${t.category} ${t.sub} ${t.note} ${store.account(t.accountId)?.label} ${store.account(t.toAccountId)?.label ?? ''} ${t.kind.name} ${t.kind == TxnKind.expense ? 'spend' : ''}'.toLowerCase().contains(query) ||
        (double.tryParse(number) != null && plain(t.amount).startsWith(number));
    final shown = _scoped(store.txns).where((t) => (span?.contains(t.date) ?? true) && (query.isEmpty || matches(t))).toList();
    return Sheet(title: 'Search', children: [
      TextField(
        controller: _field,
        autofocus: true,
        textInputAction: TextInputAction.search,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _remember(),
        decoration: InputDecoration(hintText: 'Search in $period', prefixIcon: const Icon(Icons.search_rounded)),
      ),
      if (widget.span != null)
        Padding(padding: const EdgeInsets.only(top: 10), child: Chips([widget.span!.label, 'All time'], selected: {_anyTime ? 1 : 0}, onPick: (i) => setState(() => _anyTime = i == 1))),
      if (query.isEmpty && store.searches.isNotEmpty) ...[
        Heading('Recent', more: 'Clear', onMore: () => guard(context, () => store.saveSearches([]))),
        Chips(store.searches, selected: const {}, onPick: (i) => setState(() => _field.text = store.searches[i])),
      ],
      if (query.isNotEmpty && shown.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 12, children: [
            Text('${shown.length} ${shown.length == 1 ? 'entry' : 'entries'} · $period', style: TextStyle(fontSize: 12, color: s.mute)),
            if (sumOf(shown, TxnKind.expense) case final spent when spent > 0) Text('Spent ${money(spent)}', style: TextStyle(fontSize: 12, color: s.bad)),
            if (sumOf(shown, TxnKind.income) case final got when got > 0) Text('Received ${money(got)}', style: TextStyle(fontSize: 12, color: s.good)),
          ]),
        ),
      if (shown.isEmpty) Padding(padding: const EdgeInsets.all(32), child: Text('No entries', textAlign: TextAlign.center, style: TextStyle(color: s.mute))) else ..._rows(shown),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.search) return _searchPage();
    final s = context.skin, store = context.store;
    final today = dateOnly(DateTime.now());
    final account = store.account(widget.account);
    final all = _scoped(store.txns).toList();
    final newest = all.isEmpty || all.first.date.isBefore(today) ? today : dateOnly(all.first.date);
    final span = _range == Range.all ? Span(Range.all, all.isEmpty ? today : dateOnly(all.last.date), newest) : Span.of(_range, 0, _at, _at);
    final within = all.where((t) => span.contains(t.date)).toList();
    final shown = widget.account != null ? within : within.where((t) => _income ? t.kind == TxnKind.income : t.kind != TxnKind.income).toList();
    final pushed = ModalRoute.of(context)?.canPop ?? false;
    final title = widget.category ?? account?.label ?? 'Activity';

    Widget tab(bool income, String label, int value) => Expanded(
          child: Semantics(
            selected: income == _income,
            child: Tile(
              color: income == _income ? tabAccent(context) : Color.alphaBlend(s.onHero.withValues(alpha: 0.12), s.hero),
              onTap: () => setState(() => _income = income),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: income == _income ? onTint : s.onHero),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(income == _income ? '✓ $label' : label, style: const TextStyle(fontSize: 12)),
                  SizedBox(height: tall(context, 28), child: FittedBox(fit: BoxFit.scaleDown, child: Text(money(value), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)))),
                ]),
              ),
            ),
          ),
        );

    const ranges = [Range.day, Range.week, Range.month, Range.year, Range.all];
    return HeroPage(
      bottom: pushed ? SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton('Add spend', onTap: () => addEntry(context, from: widget.account)))) : null,
      header: [
        Row(children: [
          if (pushed) IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
          Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
          IconButton(tooltip: 'Search', onPressed: () => push(context, ActivityScreen(search: true, category: widget.category, account: widget.account, span: _range == Range.all ? null : span)), icon: const Icon(Icons.search_rounded)),
        ]),
        if (widget.account == null && widget.category == null) ...[
          const SizedBox(height: 12),
          Row(spacing: 10, children: [tab(false, 'Money out', sumOf(within, TxnKind.expense)), tab(true, 'Money in', sumOf(within, TxnKind.income))]),
        ],
        Segments(
          const ['Day', 'Week', 'Month', 'Year', 'All'],
          selected: ranges.indexOf(_range),
          onPick: (i) => _go(ranges[i], _at),
          ink: s.onHero,
          mute: s.heroMute,
          dot: s.onHero == Colors.white ? s.b : s.ink,
          alignment: Alignment.center,
        ),
        Row(children: [
          if (_range != Range.all) IconButton(tooltip: 'Earlier', onPressed: () => _step(-1), icon: const Icon(Icons.chevron_left_rounded)),
          Expanded(child: Text(span.label, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: s.heroMute))),
          if (_range != Range.all) IconButton(tooltip: 'Later', onPressed: () => _step(1), icon: const Icon(Icons.chevron_right_rounded)),
        ]),
      ],
      children: _rows(shown, byMonth: _range == Range.year || _range == Range.all),
    );
  }
}
