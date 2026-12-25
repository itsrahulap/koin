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
            child: GestureDetector(
              onTap: () => push(context, BudgetScreen(main.id)),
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
            )),
          ),
          if (series != null && series.values.length > 1) ...[
            Heading('Spending', more: 'View  ›', onMore: () => push(context, BudgetScreen(main.id))),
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
              onTap: () => push(context, BudgetScreen(b.id)),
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
    final cap = size.height - 6 - (size.height - 12) * limit / top;
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, cap), Offset(x + 5, cap), Paint()..color = s.bad);
    }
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

    final parts = <String, Map<String, int>>{};
    for (final t in counted) {
      final subs = parts[t.category] ??= {};
      subs[t.sub] = (subs[t.sub] ?? 0) + t.amount;
    }
    int total(Map<String, int> m) => m.values.fold(0, (a, v) => a + v);
    final ordered = parts.entries.toList()..sort((x, y) => total(y.value) - total(x.value));
    Color colour(int i) => [s.a, s.d, s.c, s.b][i % 4];
    final covers = [
      b.categories.isEmpty ? 'all categories' : '${b.categories.length} ${b.categories.length == 1 ? 'category' : 'categories'}',
      b.accounts.isEmpty ? 'all accounts' : '${b.accounts.length} ${b.accounts.length == 1 ? 'account' : 'accounts'}',
    ].join(', ');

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
    final light = s.onHero != Colors.white;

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
        Text(left < 0 ? 'Over budget by' : 'Left to spend', style: TextStyle(fontSize: 12, color: s.heroMute)),
        Amount(left.abs(), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700)),
        Text('${money(spent)} spent of ${money(b.limit)}', style: TextStyle(fontSize: 12, color: s.heroMute)),
        const SizedBox(height: 12),
        Row(spacing: 10, children: [stat('Daily average', average), stat('Daily optimal', optimal)]),
        const SizedBox(height: 12),
        if (chart.values.isNotEmpty) ...[
          Text('${chart.labels[picked]}  ·  ${money(chart.values[picked])}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          LayoutBuilder(builder: (context, box) {
            void pick(double x) => setState(() => _picked = ((x / box.maxWidth) * (chart.span - 1)).round().clamp(0, chart.values.length - 1));
            return GestureDetector(
              onTapDown: (d) => pick(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => pick(d.localPosition.dx),
              child: SizedBox(
                height: 130,
                child: Grow(
                  key: ValueKey('$_view $back'),
                  (t) => CustomPaint(size: Size(box.maxWidth, 130), painter: _Wave(chart.values, chart.forecast, chart.span, chart.line, picked, light ? s.ink : s.b, s.onHero, s.hero, t)),
                ),
              ),
            );
          }),
        ],
        Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
          for (final (i, label) in ['Daily', 'Total', b.period == Period.month ? 'Months' : 'Periods'].indexed)
            Semantics(
              selected: i == _view,
              button: true,
              child: Material(
                color: i == _view ? s.onHero : s.onHero.withValues(alpha: 0.1),
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => setState(() { _view = i; _picked = null; }),
                  child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8), child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: i == _view ? s.hero : s.onHero))),
                ),
              ),
            ),
        ]),
      ],
      children: [
        const Heading('Where it went'),
        if (ordered.isEmpty) Text('Nothing spent in this period.', style: TextStyle(color: s.mute)),
        if (spent > 0)
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Row(spacing: 3, children: [
              for (final (i, e) in ordered.indexed) Expanded(flex: (total(e.value) * 1000 ~/ spent).clamp(10, 1000), child: Container(height: 16, color: colour(i))),
            ]),
          ),
        const SizedBox(height: 8),
        for (final (i, e) in ordered.indexed) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              CircleAvatar(radius: 6, backgroundColor: colour(i)),
              const SizedBox(width: 10),
              Expanded(child: Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis)),
              Text('${total(e.value) * 100 ~/ (spent == 0 ? 1 : spent)}%', style: TextStyle(fontSize: 12, color: s.mute)),
              const SizedBox(width: 14),
              Text(money(total(e.value)), style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
          ),
          for (final x in e.value.entries.where((x) => x.key.isNotEmpty))
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 2, 0, 4),
              child: Row(children: [
                Expanded(child: Text(x.key, style: TextStyle(fontSize: 13, color: s.mute))),
                Text(money(x.value), style: TextStyle(fontSize: 13, color: s.mute)),
              ]),
            ),
        ],
        const SizedBox(height: 14),
        Tile(
          color: s.soft,
          onTap: () => push(context, BudgetForm(budget: b)),
          child: Row(children: [
            Expanded(child: Text('Counts $covers', style: const TextStyle(fontSize: 13))),
            Icon(Icons.chevron_right_rounded, color: s.mute),
          ]),
        ),
        Heading('Transactions', more: counted.isEmpty ? null : '${counted.length}'),
        if (counted.isEmpty) Text('No transactions in this period.', style: TextStyle(color: s.mute)),
        for (final (i, t) in counted.take(200).indexed) ...[
          if (i == 0 || dateOnly(t.date) != dateOnly(counted[i - 1].date))
            Padding(padding: const EdgeInsets.only(top: 8, bottom: 8), child: Text(dateOnly(t.date) == today ? 'Today' : dayText(t.date), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: s.mute))),
          txnItem(context, t, boxed: true, onTap: () => addEntry(context, existing: t)),
        ],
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
  late final _name = TextEditingController(text: widget.budget?.name ?? '');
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
    _name.dispose();
    _limit.dispose();
    _every.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.budget, s = context.skin, store = context.store;
    const periods = [Period.day, Period.week, Period.month, Period.year, Period.once];
    final accounts = store.accounts;

    Future<void> save() async {
      final limit = parseMoney(_limit.text) ?? 0;
      final every = int.tryParse(_every.text) ?? 0;
      if (_name.text.trim().isEmpty || limit <= 0) return toast(context, 'Enter a name and an amount');
      if (_period != Period.once && (every < 1 || every > 366)) return toast(context, 'Repeat must be 1 to 366');
      if (_period == Period.once && _end != null && _end!.isBefore(_start)) return toast(context, 'The end date is before the start');
      final next = Budget(
          id: b?.id, name: _name.text.trim(), limit: limit, icon: _icon, color: b?.color ?? 0, period: _period, every: _period == Period.once ? 1 : every,
          start: _start, end: _period == Period.once ? _end : null, accounts: _accounts, categories: _picked);
      if (await guard(context, () => store.saveBudget(next)) && context.mounted) Navigator.pop(context);
    }

    Widget date(String label, DateTime? value, ValueChanged<DateTime> onPick) => Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.calendar_today_rounded, size: 18),
            label: Text('$label: ${value == null ? 'none' : dayText(value)}'),
            onPressed: () async {
              final picked = await showDatePicker(context: context, initialDate: value ?? _start, firstDate: DateTime(2000), lastDate: DateTime(2100));
              if (picked != null) setState(() => onPick(picked));
            },
          ),
        );

    Widget check(bool? value, String label, VoidCallback onTap, {double indent = 0, Widget? trailing}) => Padding(
          padding: EdgeInsets.only(left: indent),
          child: Row(children: [
            Expanded(
              child: InkWell(
                onTap: onTap,
                child: Row(children: [
                  Checkbox(value: value, tristate: true, onChanged: (_) => onTap()),
                  Expanded(child: Text(label)),
                ]),
              ),
            ),
            ?trailing,
          ]),
        );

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
        TextField(controller: _name, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Name')),
        const SizedBox(height: 12),
        TextField(controller: _limit, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: moneyInput, decoration: const InputDecoration(labelText: 'Amount')),
        const SizedBox(height: 12),
        IconField(_icon, onPick: (i) => setState(() => _icon = i)),
        const Heading('Repeats'),
        Segments(const ['Day', 'Week', 'Month', 'Year', 'Once'], selected: periods.indexOf(_period), onPick: (i) => setState(() => _period = periods[i])),
        if (_period != Period.once) ...[
          const SizedBox(height: 12),
          TextField(controller: _every, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Every how many ${_period.name}s')),
        ],
        const SizedBox(height: 8),
        date('Starts', _start, (d) => _start = d),
        if (_period == Period.once) date('Ends', _end, (d) => _end = d),
        const Heading('Accounts'),
        Text('None picked means all accounts.', style: TextStyle(fontSize: 12, color: s.mute)),
        const SizedBox(height: 8),
        Chips([for (final a in accounts) a.label], selected: {for (final (i, a) in accounts.indexed) if (_accounts.contains(a.id)) i}, onPick: (i) => setState(() => _accounts.contains(accounts[i].id) ? _accounts.remove(accounts[i].id) : _accounts.add(accounts[i].id))),
        Heading('Categories', more: _picked.isEmpty ? null : 'Clear', onMore: () => setState(() => _picked = {})),
        Text('None picked means all spends. Open a category to pick subcategories.', style: TextStyle(fontSize: 12, color: s.mute)),
        for (final c in expenseCategories) ...[
          check(
            _picked.contains(c.name) ? true : (_picked.any((e) => e.startsWith('${c.name}/')) ? null : false),
            c.name,
            () => setState(() => _picked = toggleCategory(_picked, c)),
            trailing: c.subs.isEmpty
                ? null
                : IconButton(tooltip: 'Subcategories of ${c.name}', onPressed: () => setState(() => _open = _open == c.name ? null : c.name), icon: Icon(_open == c.name ? Icons.expand_less_rounded : Icons.expand_more_rounded)),
          ),
          if (_open == c.name)
            for (final sub in c.subs)
              check(_picked.contains(c.name) || _picked.contains('${c.name}/$sub'), sub, () => setState(() => _picked = toggleCategory(_picked, c, sub)), indent: 32),
        ],
      ],
    );
  }
}
