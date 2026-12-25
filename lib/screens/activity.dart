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
  var _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _day;
  var _source = 0;
  late String? _category = widget.category;
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final query = _query.trim().toLowerCase();
    final shown = store.txns.where((t) {
      if (query.isEmpty && !(t.date.year == _month.year && t.date.month == _month.month)) return false;
      if (_day != null && dateOnly(t.date) != _day) return false;
      final account = store.account(t.accountId);
      if (_source != 0 && (account == null || isCard(account) != (_source == 2))) return false;
      if (_category != null && t.category != _category) return false;
      return query.isEmpty || '${t.category} ${t.sub} ${t.note} ${account?.label}'.toLowerCase().contains(query);
    }).toList();
    final days = <DateTime, List<Txn>>{};
    for (final t in shown) {
      (days[dateOnly(t.date)] ??= []).add(t);
    }
    final rows = [for (final e in days.entries) ...<Object>[e.key, ...e.value]];
    final anchor = _day ?? (_month.year == DateTime.now().year && _month.month == DateTime.now().month ? dateOnly(DateTime.now()) : _month);
    final week = [for (var i = -3; i <= 3; i++) addDays(anchor, i)];
    final names = {for (final t in store.txns) if (t.kind != TxnKind.transfer) t.category}.toList()..sort();

    return Sheet(
      title: widget.search ? 'Search' : 'Activity',
      bottom: widget.search ? null : Padding(padding: const EdgeInsets.fromLTRB(48, 6, 48, 10), child: BigButton('Add spend', onTap: () => addEntry(context))),
      children: [
        if (widget.search)
          TextField(autofocus: true, onChanged: (v) => setState(() => _query = v), decoration: const InputDecoration(hintText: 'Search by note or category', prefixIcon: Icon(Icons.search_rounded)))
        else ...[
          Row(children: [
            IconButton(tooltip: 'Previous month', onPressed: () => setState(() { _month = DateTime(_month.year, _month.month - 1); _day = null; }), icon: const Icon(Icons.chevron_left_rounded)),
            Expanded(child: Text('${monthNames[_month.month - 1]} ${_month.year} · ${money(-sumOf(shown, TxnKind.expense))}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600))),
            IconButton(tooltip: 'Next month', onPressed: () => setState(() { _month = DateTime(_month.year, _month.month + 1); _day = null; }), icon: const Icon(Icons.chevron_right_rounded)),
          ]),
          Row(children: [
            for (final d in week)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: d == _day,
                  label: dayText(d),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => setState(() {
                      _day = _day == d ? null : d;
                      _month = DateTime(d.year, d.month);
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(color: d == _day ? s.hero : null, borderRadius: BorderRadius.circular(18)),
                      child: Column(children: [
                        Text(const ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'][d.weekday - 1], style: TextStyle(fontSize: 10, color: d == _day ? s.onHero : s.mute)),
                        Text('${d.day}', style: TextStyle(fontWeight: FontWeight.w700, color: d == _day ? s.onHero : s.ink)),
                        Container(width: 12, height: 3, margin: const EdgeInsets.only(top: 4), color: spendsIn(store, d, d).isEmpty ? Colors.transparent : s.b),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ],
        const SizedBox(height: 12),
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
              child: Text('${row == dateOnly(DateTime.now()) ? 'Today' : dayText(row)} · ${money(-sumOf(days[row]!, TxnKind.expense))}', style: const TextStyle(fontWeight: FontWeight.w600)),
            )
          else
            txnItem(context, row as Txn, boxed: true, onTap: () => addEntry(context, existing: row)),
        if (rows.length > 400) Padding(padding: const EdgeInsets.all(16), child: Text('Pick a day or filter to see more.', textAlign: TextAlign.center, style: TextStyle(color: s.mute))),
      ],
    );
  }
}
