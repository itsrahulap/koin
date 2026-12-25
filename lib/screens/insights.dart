import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../period.dart';
import '../ui.dart';
import 'activity.dart';
import 'add.dart';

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
    final today = DateTime.now();
    final span = Span.of(_range, _offset, today, store.txns.isEmpty ? today : store.txns.last.date);
    final parts = byCategory(_range == Range.all ? store.txns : spendsIn(store, span.start, span.last));
    final total = parts.values.fold(0, (a, b) => a + b);
    Color colour(String name, int i) => [s.a, s.b, s.c, s.d, s.mute, s.ink][i % 6];
    final label = switch (_range) {
      Range.all => 'All time',
      Range.week => '${shortDate(span.start)} – ${shortDate(span.last)}',
      Range.year => '${span.start.year}',
      _ => '${monthNames[span.start.month - 1]} ${span.start.year}',
    };
    return Sheet(title: 'Insights', children: [
      Segments(const ['Week', 'Month', 'Year', 'All'], selected: const [Range.week, Range.month, Range.year, Range.all].indexOf(_range), onPick: (i) => setState(() {
        _range = const [Range.week, Range.month, Range.year, Range.all][i];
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
      Donut(
        [for (final (i, e) in parts.entries.indexed) (e.value, colour(e.key, i))],
        key: ValueKey('$label$total'),
        center: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: 140, child: FittedBox(fit: BoxFit.scaleDown, child: Text(money(total), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)))),
          Text('spent', style: TextStyle(fontSize: 12, color: s.mute)),
        ]),
      ),
      const Heading('Where it went'),
      if (parts.isEmpty) Text('Nothing spent in this period.', style: TextStyle(color: s.mute)),
      LayoutBuilder(
        builder: (context, box) => Wrap(spacing: 12, runSpacing: 12, children: [
          for (final (i, e) in parts.entries.indexed)
            Tile(
              color: s.soft,
              width: (box.maxWidth - 12) / 2,
              onTap: () => push(context, CategoryDetailScreen(e.key, span: span)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CircleAvatar(radius: 24, backgroundColor: colour(e.key, i), child: Text('${total == 0 ? 0 : e.value * 100 ~/ total}%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: i % 6 >= 4 ? s.sheet : onTint))),
                const SizedBox(height: 14),
                Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(money(-e.value), style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
        ]),
      ),
      const Heading('Month by month'),
      Bars(lastMonths(store, (_) => true)),
    ]);
  }
}

class CategoryDetailScreen extends StatelessWidget {
  const CategoryDetailScreen(this.name, {super.key, this.span});
  final String name;
  final Span? span;

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final today = dateOnly(DateTime.now());
    final period = span ?? Span.of(Range.month, 0, today, today);
    final within = period.range == Range.all ? store.txns : store.txns.where((t) => period.contains(t.date)).toList();
    final current = period.range == Range.month && period.contains(today);
    final spends = within.where((t) => t.kind == TxnKind.expense && t.category == name).toList();
    final subs = <String, int>{};
    for (final t in spends) {
      subs[t.sub.isEmpty ? 'No subcategory' : t.sub] = (subs[t.sub.isEmpty ? 'No subcategory' : t.sub] ?? 0) + t.amount;
    }
    final budget = current ? store.budgets.where((b) => b.categories.length == 1 && b.categories.first == name).firstOrNull : null;
    final ordered = byCategory(within).keys.toList();
    final next = ordered.length > 1 ? ordered[(ordered.indexOf(name) + 1) % ordered.length] : null;
    Widget fact(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: 12, color: s.mute)),
            Text(value, style: const TextStyle(fontSize: 18)),
          ]),
        );
    return Sheet(
      title: name,
      action: '+ Add spend',
      onAction: () => addEntry(context),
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
            width: 170,
            height: 170,
            decoration: BoxDecoration(shape: BoxShape.circle, color: s.a.withValues(alpha: 0.6)),
            child: Center(
              child: Container(
                width: 116,
                height: 116,
                decoration: BoxDecoration(shape: BoxShape.circle, color: s.sheet, boxShadow: const [BoxShadow(color: Color(0x2A2A3A66), blurRadius: 24, offset: Offset(0, 10))]),
                child: Icon(categoryNamed(name, TxnKind.expense).iconFor(''), size: 60),
              ),
            ),
          ),
        ]),
        TextButton(onPressed: () => push(context, ActivityScreen(category: name)), child: const Text('See all spends')),
        const Heading('Compare months'),
        Bars(lastMonths(store, (t) => t.category == name)),
        const SizedBox(height: 20),
        if (next != null) BigButton('Next: $next', onTap: () => Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => CategoryDetailScreen(next, span: span)))),
      ],
    );
  }
}
