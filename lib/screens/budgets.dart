import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../period.dart';
import '../ui.dart';
import 'add.dart';
import 'home.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final today = dateOnly(DateTime.now());
    final budgets = store.budgets;
    final main = budgets.where((b) => b.categories.isEmpty && b.period == Period.month).firstOrNull;
    final spent = main == null ? 0 : budgetSpent(main, store.txns, today);
    final left = main == null ? 0 : main.limit - spent;
    final rest = budgets.where((b) => b.id != main?.id).toList();

    Widget envelope(Budget b, int i, double width) {
      final used = budgetSpent(b, store.txns, today), left = b.limit - used;
      final kept = b.limit > 0 ? (left / b.limit).clamp(0.0, 1.0) : 0.0;
      final low = b.limit > 0 && used / b.limit > 0.8;
      return SizedBox(
        width: width,
        height: tall(context, 140),
        child: Press((onPress) => ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Material(
                color: s.soft,
                child: InkWell(
                  onTap: () => push(context, BudgetScreen(b.id)),
                  onHighlightChanged: onPress,
                  child: Stack(fit: StackFit.expand, children: [
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Grow((t) => FractionallySizedBox(heightFactor: (left < 0 ? 1 : kept) * t, widthFactor: 1, child: ColoredBox(color: (low ? const Color(0xFFF6B8B8) : s.tints[i % 4]).withValues(alpha: s.dark ? 0.3 : 1)))),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: DefaultTextStyle.merge(
                        style: TextStyle(color: s.ink),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(b.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                          const Spacer(),
                          SizedBox(height: tall(context, 26), child: FittedBox(child: Text(money(left.abs()), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)))),
                          Text(left < 0 ? 'over' : (low ? 'left · nearly used' : 'left'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                        ]),
                      ),
                    ),
                  ]),
                ),
              ),
            )),
      );
    }

    return HeroPage(
      header: [
        Row(children: [
          const Expanded(child: Text('Budgets', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
          if (rest.length > 1)
            IconButton(
              tooltip: 'Reorder budgets',
              onPressed: () => reorderSheet(context, (store) => [for (final b in store.budgets) if (b.id != main?.id) (b.id, b.name)], (store, from, to) {
                final ids = [for (final b in store.budgets) if (b.id != main?.id) b.id];
                return store.moveBudget(ids[from], ids[to]);
              }),
              icon: const Icon(Icons.swap_vert_rounded),
            ),
          IconButton(tooltip: 'New budget', onPressed: () => push(context, const BudgetForm()), icon: const Icon(Icons.add_rounded)),
        ]),
        if (main != null) ...[
          const SizedBox(height: 8),
          Semantics(
            button: true,
            child: GestureDetector(
              onTap: () => push(context, BudgetScreen(main.id)),
              child: Donut(
                [(left.clamp(0, main.limit), s.onHero == Colors.white ? s.b : s.ink), (spent.clamp(0, main.limit), s.onHero.withValues(alpha: 0.2))],
                size: 200,
                stroke: 18,
                track: s.onHero.withValues(alpha: 0.2),
                center: SizedBox(
                  width: 140,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    FittedBox(child: Amount(left, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: s.onHero))),
                    Text('left of ${money(main.limit)}', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: s.heroMute)),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ],
      children: [
        if (budgets.isEmpty) Text('No budgets yet.', style: TextStyle(color: s.mute)),
        LayoutBuilder(
          builder: (context, box) => Wrap(spacing: 12, runSpacing: 12, children: [
            for (final (i, b) in rest.indexed) envelope(b, i, (box.maxWidth - 12) / 2),
          ]),
        ),
      ],
    );
  }
}

class BudgetScreen extends StatefulWidget {
  const BudgetScreen(this.id, {super.key});
  final String id;
  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  var _back = 0;
  var _view = 0;
  int? _picked;
  var _limit = 200;

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final b = store.budgets.where((x) => x.id == widget.id).firstOrNull;
    if (b == null) return const Sheet(title: 'Budget', children: [Text('This budget was deleted.')]);
    final today = dateOnly(DateTime.now());
    final periods = budgetPeriods(b, today);
    final back = _back.clamp(0, periods.length - 1);
    final at = periods.length - 1 - back;
    final window = periods[at];
    final counted = between(store.txns, window.from, window.to).where((t) => budgetCounts(b, t)).toList();
    final spent = sumOf(counted, TxnKind.expense), left = b.limit - spent;
    int days(DateTime from, DateTime to) => to.difference(from).inHours ~/ 24 + 1;
    final open = window.to.year == 9999;
    final running = !today.isBefore(window.from) && !today.isAfter(window.to);
    final passed = today.isBefore(window.from) ? 0 : days(window.from, today.isAfter(window.to) ? window.to : today);
    final remaining = running && !open ? days(today, window.to) : 0;
    int rupees(int paise) => paise ~/ 100 * 100;
    final average = passed > 0 ? rupees(spent ~/ passed) : 0;
    final optimal = left > 0 && remaining > 0 ? rupees(left ~/ remaining) : 0;
    final chart = _chart(b, counted, window, periods, at, today, optimal);
    final picked = _picked != null && _picked! < chart.values.length ? _picked! : chart.values.length - 1;

    final parts = <String, int>{};
    final subs = <String, Map<String, int>>{};
    for (final t in counted) {
      parts[t.category] = (parts[t.category] ?? 0) + t.amount;
      final inner = subs[t.category] ??= {};
      inner[t.sub] = (inner[t.sub] ?? 0) + t.amount;
    }

    Widget stat(String label, int value) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(color: s.onHero.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              FittedBox(child: Text(money(value), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
              Text(label, style: TextStyle(fontSize: 11, color: s.heroMute)),
            ]),
          ),
        );
    Widget total(Color color, String label, int value, {Color? ink}) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(fontSize: 12, color: s.mute)),
              SizedBox(height: 32, child: FittedBox(child: Amount(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: ink)))),
            ]),
          ),
        );

    return HeroPage(
      header: [
        Row(children: [
          IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
          Expanded(child: Text(b.name, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          IconButton(tooltip: 'Edit budget', onPressed: () => push(context, BudgetForm(budget: b)), icon: const Icon(Icons.edit_rounded)),
        ]),
        Row(children: [
          IconButton(tooltip: 'Earlier period', onPressed: back < periods.length - 1 ? () => setState(() { _back = back + 1; _picked = null; }) : null, icon: const Icon(Icons.chevron_left_rounded)),
          Expanded(child: Text(open ? 'From ${dayText(window.from)}' : '${shortDate(window.from)} – ${dayText(window.to)}', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: s.heroMute))),
          IconButton(tooltip: 'Later period', onPressed: back > 0 ? () => setState(() { _back = back - 1; _picked = null; }) : null, icon: const Icon(Icons.chevron_right_rounded)),
        ]),
        const SizedBox(height: 8),
        Row(spacing: 10, children: [stat('Daily average', average), stat('Daily optimal', optimal)]),
      ],
      children: [
        Row(spacing: 10, children: [
          total(s.soft, 'Spent of ${money(b.limit)}', spent),
          total(s.soft, left < 0 ? 'Over by' : 'Left', left.abs(), ink: left < 0 ? s.bad : null),
        ]),
        const SizedBox(height: 10),
        Segments(
          ['Daily', 'Total', b.period == Period.month ? 'Months' : 'Periods'],
          selected: _view,
          alignment: Alignment.center,
          onPick: (i) => setState(() { _view = i; _picked = null; }),
        ),
        if (chart.values.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: s.soft, borderRadius: BorderRadius.circular(20)),
            child: Column(children: [
              Text('${chart.labels[picked]}  ·  ${money(chart.values[picked])}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              LayoutBuilder(builder: (context, box) {
                void pick(double x) => setState(() => _picked = ((x / box.maxWidth) * (chart.span - 1)).round().clamp(0, chart.values.length - 1));
                return Semantics(label: 'Budget chart, ${chart.labels[picked]} ${money(chart.values[picked])}', child: GestureDetector(
                  onTapDown: (d) => pick(d.localPosition.dx),
                  onHorizontalDragUpdate: (d) => pick(d.localPosition.dx),
                  child: SizedBox(
                    height: 130,
                    child: Grow(
                      key: ValueKey('$_view $back'),
                      (t) => CustomPaint(size: Size(box.maxWidth, 130), painter: _Wave(chart.values, chart.forecast, chart.span, chart.line, picked, s.good, s.ink, s.soft, t)),
                    ),
                  ),
                ));
              }),
            ]),
          ),
        ],
        const Heading('Where it went'),
        Breakdown(parts, subs: subs),
        Heading('Transactions', more: counted.isEmpty ? null : '${counted.length}'),
        if (counted.isEmpty) Text('No transactions in this period.', style: TextStyle(color: s.mute)),
        for (final (i, t) in counted.take(_limit).indexed) ...[
          if (i == 0 || dateOnly(t.date) != dateOnly(counted[i - 1].date))
            Padding(padding: const EdgeInsets.only(top: 8, bottom: 8), child: Text(dateOnly(t.date) == today ? 'Today' : dayText(t.date), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: s.mute))),
          txnItem(context, t, boxed: true, onTap: () => addEntry(context, existing: t)),
        ],
        if (counted.length > _limit) TextButton(onPressed: () => setState(() => _limit += 200), child: const Text('Show more')),
      ],
    );
  }

  ({List<int> values, List<int> forecast, int span, int? line, List<String> labels}) _chart(Budget b, List<Txn> counted, ({DateTime from, DateTime to}) window, List<({DateTime from, DateTime to})> periods, int at, DateTime today, int optimal) {
    if (_view == 2) {
      final shown = periods.sublist(at >= 5 ? at - 5 : 0, at + 1);
      final values = [for (final p in shown) sumOf(between(context.store.txns, p.from, p.to).where((t) => budgetCounts(b, t)), TxnKind.expense)];
      return (values: values, forecast: const [], span: values.length, line: b.limit, labels: [for (final p in shown) shortDate(p.from)]);
    }
    final series = budgetSeries(counted, window, today);
    final actual = series.values.take(series.actual).toList();
    if (_view == 1) {
      return (values: actual, forecast: series.values.skip(series.actual).toList(), span: series.values.length, line: b.limit, labels: [for (final d in series.days.take(series.actual)) shortDate(d)]);
    }
    final values = [for (var i = 0; i < actual.length; i++) actual[i] - (i == 0 ? 0 : actual[i - 1])];
    return (values: values, forecast: const [], span: series.days.length, line: series.monthly || optimal == 0 ? null : optimal, labels: [for (final d in series.days.take(series.actual)) series.monthly ? monthNames[d.month - 1] : shortDate(d)]);
  }
}

class _Wave extends CustomPainter {
  _Wave(this.values, this.forecast, this.span, this.line, this.picked, this.ink, this.on, this.back, this.grow);
  final List<int> values, forecast;
  final int span, picked;
  final int? line;
  final Color ink, on, back;
  final double grow;

  Path _curve(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i], mid = (a.dx + b.dx) / 2;
      path.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    var top = line ?? 1;
    for (final v in [...values, ...forecast]) {
      if (v > top) top = v;
    }
    Offset at(int i, int v) => Offset(span < 2 ? size.width / 2 : 8 + (size.width - 16) * i / (span - 1), size.height - 10 - (size.height - 24) * v * grow / top);
    final points = [for (var i = 0; i < values.length; i++) at(i, values[i])];
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3
      ..color = ink;
    if (line != null) {
      final y = size.height - 10 - (size.height - 24) * line! / top;
      for (var x = 0.0; x < size.width; x += 10) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), Paint()..color = on.withValues(alpha: 0.45));
      }
    }
    if (points.length > 1) {
      final curve = _curve(points);
      final area = Path.from(curve)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();
      canvas.drawPath(area, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [ink.withValues(alpha: 0.4), ink.withValues(alpha: 0)]).createShader(Offset.zero & size));
      canvas.drawPath(curve, stroke);
    }
    if (forecast.isNotEmpty) {
      final ahead = [points.last, for (var i = 0; i < forecast.length; i++) at(values.length + i, forecast[i])];
      for (final metric in _curve(ahead).computeMetrics()) {
        for (var d = 0.0; d < metric.length; d += 9) {
          canvas.drawPath(metric.extractPath(d, d + 3), stroke);
        }
      }
    }
    canvas.drawCircle(points[picked], 6, Paint()..color = back);
    canvas.drawCircle(points[picked], 6, stroke);
  }

  @override
  bool shouldRepaint(_Wave old) => true;
}

class BudgetForm extends StatefulWidget {
  const BudgetForm({super.key, this.budget});
  final Budget? budget;
  @override
  State<BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends State<BudgetForm> {
  late var _name = widget.budget?.name ?? '';
  late final _limit = TextEditingController(text: widget.budget == null ? '' : plain(widget.budget!.limit));
  late final _every = TextEditingController(text: '${widget.budget?.every ?? 1}');
  late var _period = widget.budget?.period ?? Period.month;
  late var _start = widget.budget?.start ?? DateTime(DateTime.now().year, DateTime.now().month);
  late var _end = widget.budget?.end;
  late var _icon = widget.budget?.icon ?? 0;
  late var _picked = {...?widget.budget?.categories};
  late final _accounts = {...?widget.budget?.accounts};
  String? _open;
  @override
  void dispose() {
    _limit.dispose();
    _every.dispose();
    super.dispose();
  }

  Future<void> _part(String title, List<Widget> Function(BuildContext, VoidCallback Function(VoidCallback)) body) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: context.skin.sheet,
        builder: (_) => StatefulBuilder(builder: (c, setSheet) {
          VoidCallback change(VoidCallback f) => () {
                setState(f);
                setSheet(() {});
              };
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.75),
              child: ListView(shrinkWrap: true, padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(c).bottom), children: [
                Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                ...body(c, change),
                const SizedBox(height: 12),
                BigButton('Done', onTap: () => Navigator.pop(c)),
              ]),
            ),
          );
        }),
      );

  Future<void> _repeats() {
    const periods = [Period.day, Period.week, Period.month, Period.year, Period.once];
    return _part('Repeats', (c, change) {
      Widget date(String label, DateTime? value, ValueChanged<DateTime> onPick) => Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.calendar_today_rounded, size: 18),
              label: Text('$label: ${value == null ? 'none' : dayText(value)}'),
              onPressed: () async {
                final picked = await showDatePicker(context: c, initialDate: value ?? _start, firstDate: DateTime(2000), lastDate: DateTime(2100));
                if (picked != null) change(() => onPick(picked))();
              },
            ),
          );
      return [
        Segments(const ['Day', 'Week', 'Month', 'Year', 'Once'], selected: periods.indexOf(_period), onPick: (i) => change(() => _period = periods[i])()),
        if (_period != Period.once) ...[
          const SizedBox(height: 12),
          TextField(controller: _every, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Every how many ${_period.name}s')),
        ],
        const SizedBox(height: 8),
        date('Starts', _start, (d) => _start = d),
        if (_period == Period.once) date('Ends', _end, (d) => _end = d),
      ];
    });
  }

  Future<void> _categories() => _part('Categories', (c, change) {
        final s = c.skin;
        Widget check(bool? value, String label, VoidCallback onTap, {double indent = 0, Widget? trailing}) => Padding(
              padding: EdgeInsets.only(left: indent),
              child: Row(children: [
                Expanded(
                  child: MergeSemantics(
                    child: InkWell(
                      onTap: onTap,
                      child: Row(children: [
                        Checkbox(value: value, tristate: true, onChanged: (_) => onTap()),
                        Expanded(child: Text(label)),
                      ]),
                    ),
                  ),
                ),
                ?trailing,
              ]),
            );
        return [
          Text('None picked means all spends. Open a category to pick subcategories.', style: TextStyle(fontSize: 12, color: s.mute)),
          if (_picked.isNotEmpty) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: change(() => _picked = {}), child: const Text('Clear'))),
          for (final x in expenseCategories) ...[
            check(
              _picked.contains(x.name) ? true : (_picked.any((e) => e.startsWith('${x.name}/')) ? null : false),
              x.name,
              change(() => _picked = toggleCategory(_picked, x)),
              trailing: x.subs.isEmpty
                  ? null
                  : IconButton(tooltip: 'Subcategories of ${x.name}', onPressed: change(() => _open = _open == x.name ? null : x.name), icon: Icon(_open == x.name ? Icons.expand_less_rounded : Icons.expand_more_rounded)),
            ),
            if (_open == x.name)
              for (final sub in x.subs) check(_picked.contains(x.name) || _picked.contains('${x.name}/$sub'), sub, change(() => _picked = toggleCategory(_picked, x, sub)), indent: 32),
          ],
        ];
      });

  Future<void> _pickAccounts() => _part('Accounts', (c, change) {
        final accounts = c.store.accounts;
        return [
          Text('None picked means all accounts.', style: TextStyle(fontSize: 12, color: c.skin.mute)),
          const SizedBox(height: 8),
          Chips([for (final a in accounts) a.label], selected: {for (final (i, a) in accounts.indexed) if (_accounts.contains(a.id)) i}, onPick: (i) => change(() => _accounts.contains(accounts[i].id) ? _accounts.remove(accounts[i].id) : _accounts.add(accounts[i].id))()),
        ];
      });

  @override
  Widget build(BuildContext context) {
    final b = widget.budget, s = context.skin, store = context.store;

    Future<void> save() async {
      final limit = parseMoney(_limit.text) ?? 0;
      final every = int.tryParse(_every.text) ?? 0;
      if (_name.trim().isEmpty || limit <= 0) return toast(context, 'Enter a name and an amount');
      if (_period != Period.once && (every < 1 || every > 366)) return toast(context, 'Repeat must be 1 to 366');
      if (_period == Period.once && _end != null && _end!.isBefore(_start)) return toast(context, 'The end date is before the start');
      final next = Budget(
          id: b?.id, name: _name.trim(), limit: limit, icon: _icon, color: b?.color ?? 0, period: _period, every: _period == Period.once ? 1 : every,
          start: _start, end: _period == Period.once ? _end : null, accounts: _accounts, categories: _picked);
      if (await guard(context, () => store.saveBudget(next)) && context.mounted) Navigator.pop(context);
    }

    final every = int.tryParse(_every.text) ?? 1;
    final repeats = _period == Period.once
        ? 'Once, from ${shortDate(_start)}${_end == null ? '' : ' to ${shortDate(_end!)}'}'
        : 'Every ${every == 1 ? _period.name : '$every ${_period.name}s'}, from ${shortDate(_start)}';
    final accounts = [for (final a in store.accounts) if (_accounts.contains(a.id)) a.label];
    final categories = [for (final c in _picked) c.replaceFirst('/', ' › ')];

    return Sheet(
      title: b == null ? 'New budget' : 'Edit budget',
      bottom: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton('Save', onTap: save)),
      onDelete: b == null
          ? null
          : () async {
              if (!await confirm(context, 'Delete ${b.name}?', 'Delete') || !context.mounted) return;
              final navigator = Navigator.of(context);
              if (await guard(context, () => store.deleteBudget(b.id))) navigator.popUntil((r) => r.isFirst);
            },
      children: [
        Text('Amount', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: s.mute)),
        TextField(
          controller: _limit,
          textAlign: TextAlign.center,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: moneyInput,
          style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800),
          decoration: const InputDecoration(hintText: '₹0', filled: false, border: InputBorder.none),
        ),
        const SizedBox(height: 12),
        PickRow(icon: Icons.label_rounded, tint: s.a, label: 'Name', value: _name.isEmpty ? 'Add a name' : _name, onTap: () async {
          final name = await askText(context, 'Name', _name);
          if (name != null && mounted) setState(() => _name = name);
        }),
        PickRow(icon: Icons.repeat_rounded, tint: s.b, label: 'Repeats', value: repeats, onTap: () async {
          await _repeats();
          if (mounted) setState(() {});
        }),
        PickRow(icon: Icons.category_rounded, tint: s.c, label: 'Categories', value: categories.isEmpty ? 'All spends' : categories.join(', '), onTap: _categories),
        PickRow(icon: Icons.account_balance_rounded, tint: s.d, label: 'Accounts', value: accounts.isEmpty ? 'All accounts' : accounts.join(', '), onTap: _pickAccounts),
        PickRow(icon: appIcons[_icon], tint: s.a, label: 'Icon', value: 'Change', onTap: () async {
          final picked = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => IconScreen(_icon, name: _name)));
          if (picked != null && mounted) setState(() => _icon = picked);
        }),
      ],
    );
  }
}
