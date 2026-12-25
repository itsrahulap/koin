import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../ui.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final today = dateOnly(DateTime.now());
    final budgets = store.budgets;
    final main = budgets.where((b) => b.categories.isEmpty && b.period == Period.month).firstOrNull;
    final spent = main == null ? 0 : budgetSpent(main, store.txns, today);
    final window = main == null ? null : budgetWindow(main, today);
    final daysLeft = window == null ? 0 : window.to.difference(today).inDays + 1;
    final left = main == null ? 0 : main.limit - spent;
    final used = main == null || main.limit == 0 ? 0 : spent * 100 ~/ main.limit;
    final series = main == null ? null : budgetSeries(store.txns.where((t) => budgetCounts(main, t)), window!, today);
    Widget stat(String value, String label) => Expanded(
          child: Column(children: [
            FittedBox(child: Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w300))),
            Text(label, style: TextStyle(fontSize: 12, color: s.mute)),
          ]),
        );
    Decoration soft() => BoxDecoration(shape: BoxShape.circle, color: s.soft, boxShadow: const [BoxShadow(color: Color(0x2A2A3A66), blurRadius: 24, offset: Offset(0, 10))]);
    return Sheet(
      title: 'Budgets',
      action: '+ New',
      onAction: () => push(context, const BudgetForm()),
      children: [
        if (main != null) ...[
          Row(children: [
            stat('$used%', 'used'),
            stat(money(left > 0 && daysLeft > 0 ? left ~/ daysLeft ~/ 100 * 100 : 0), 'per day'),
            stat('$daysLeft', 'days left'),
          ]),
          const SizedBox(height: 16),
          Center(
            child: Container(
              width: 224,
              height: 224,
              decoration: soft(),
              child: Stack(alignment: Alignment.center, children: [
                Donut([(spent.clamp(0, main.limit), s.b), ((main.limit - spent).clamp(0, main.limit), s.line)], size: 200, stroke: 14, center: const SizedBox()),
                Container(width: 148, height: 148, decoration: soft()),
                SizedBox(
                  width: 130,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    FittedBox(child: Amount(left, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w300))),
                    Text('left of ${money(main.limit)}', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: s.mute)),
                  ]),
                ),
              ]),
            ),
          ),
          if (series != null && series.values.length > 1) ...[
            Heading('Spending', more: 'Edit', onMore: () => push(context, BudgetForm(budget: main))),
            SizedBox(height: 130, child: Grow((t) => CustomPaint(painter: _Growth(series.values, series.actual, main.limit, s, t), size: Size.infinite))),
            Text('${money(spent)} so far · ${money(series.values.last)} by ${shortDate(window!.to)}', style: TextStyle(fontSize: 12, color: s.mute)),
          ],
        ],
        const Heading('All budgets'),
        for (final b in budgets)
          () {
            final used = budgetSpent(b, store.txns, today), left = b.limit - used;
            final ratio = b.limit > 0 ? used / b.limit : 0.0;
            return Item(
              boxed: true,
              icon: appIcons[b.icon],
              tint: s.tints[b.icon % 4],
              title: b.name,
              sub: '${money(used)} of ${money(b.limit)}',
              value: money(left.abs()),
              note: left < 0 ? 'over' : 'left',
              color: left < 0 ? s.bad : null,
              progress: ratio,
              progressColor: ratio > 1 ? s.bad : (ratio > 0.8 ? s.warn : s.good),
              onTap: () => push(context, BudgetForm(budget: b)),
            );
          }(),
        if (budgets.isEmpty) Text('No budgets yet.', style: TextStyle(color: s.mute)),
      ],
    );
  }
}

class _Growth extends CustomPainter {
  _Growth(this.values, this.actual, this.limit, this.s, this.grow);
  final List<int> values;
  final int actual, limit;
  final Skin s;
  final double grow;
  @override
  void paint(Canvas canvas, Size size) {
    var top = limit;
    for (final v in values) {
      if (v > top) top = v;
    }
    if (top <= 0 || values.length < 2) return;
    Offset at(int i) => Offset(6 + (size.width - 12) * i / (values.length - 1), size.height - 6 - (size.height - 12) * values[i] * grow / top);
    if (actual < values.length) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(at(actual > 0 ? actual - 1 : 0).dx, 0, size.width, size.height), const Radius.circular(10)), Paint()..color = s.a.withValues(alpha: 0.35));
    }
    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      line.lineTo(at(i).dx, at(i).dy);
    }
    final area = Path.from(line)
      ..lineTo(at(values.length - 1).dx, size.height)
      ..lineTo(at(0).dx, size.height)
      ..close();
    canvas.drawPath(area, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [s.b.withValues(alpha: 0.5), s.b.withValues(alpha: 0)]).createShader(Offset.zero & size));
    canvas.drawPath(line, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = s.mute);
    if (actual > 0) {
      canvas.drawCircle(at(actual - 1), 7, Paint()..color = s.sheet);
      canvas.drawCircle(at(actual - 1), 6, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = s.good);
    }
  }

  @override
  bool shouldRepaint(_Growth old) => true;
}

class BudgetForm extends StatefulWidget {
  const BudgetForm({super.key, this.budget});
  final Budget? budget;
  @override
  State<BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends State<BudgetForm> {
  late final _name = TextEditingController(text: widget.budget?.name ?? '');
  late final _limit = TextEditingController(text: widget.budget == null ? '' : plain(widget.budget!.limit));
  late var _period = widget.budget?.period ?? Period.month;
  late final _picked = {...?widget.budget?.categories};

  @override
  void dispose() {
    _name.dispose();
    _limit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.budget, store = context.store;
    const periods = [Period.week, Period.month, Period.year, Period.once];
    final names = [for (final c in expenseCategories) c.name];
    Future<void> save() async {
      final limit = parseMoney(_limit.text) ?? 0;
      if (_name.text.trim().isEmpty || limit <= 0) return toast(context, 'Enter a name and an amount');
      final now = DateTime.now();
      final next = Budget(
          id: b?.id, name: _name.text.trim(), limit: limit, icon: b?.icon ?? 0, color: b?.color ?? 0, period: _period, every: b?.every ?? 1,
          start: b != null && b.period == _period ? b.start : DateTime(now.year, _period == Period.year ? 1 : now.month), end: _period == Period.once ? b?.end : null,
          accounts: b?.accounts ?? const {}, categories: _picked);
      if (await guard(context, () => store.saveBudget(next)) && context.mounted) Navigator.pop(context);
    }

    return Sheet(title: b == null ? 'New budget' : 'Edit budget', children: [
      TextField(controller: _name, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Name')),
      const SizedBox(height: 12),
      TextField(controller: _limit, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount')),
      const Heading('Every'),
      Segments(const ['Week', 'Month', 'Year', 'Once'], selected: periods.indexOf(_period).clamp(0, 3), onPick: (i) => setState(() => _period = periods[i])),
      const Heading('Categories'),
      Text('None picked means all spends.', style: TextStyle(fontSize: 12, color: context.skin.mute)),
      const SizedBox(height: 8),
      Chips(names, selected: {for (final (i, n) in names.indexed) if (_picked.contains(n)) i}, onPick: (i) => setState(() => _picked.contains(names[i]) ? _picked.remove(names[i]) : _picked.add(names[i]))),
      const SizedBox(height: 24),
      BigButton('Save', onTap: save),
      if (b != null)
        TextButton(
          onPressed: () async {
            if (!await confirm(context, 'Delete ${b.name}?', 'Delete') || !context.mounted) return;
            if (await guard(context, () => store.deleteBudget(b.id)) && context.mounted) Navigator.pop(context);
          },
          child: Text('Delete', style: TextStyle(color: context.skin.bad)),
        ),
    ]);
  }
}
