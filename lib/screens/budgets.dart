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

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final b = store.budgets.where((x) => x.id == widget.id).firstOrNull;
    if (b == null) return const Sheet(title: 'Budget', children: [Text('This budget was deleted.')]);
    final today = dateOnly(DateTime.now());
    final periods = budgetPeriods(b, today);
    final back = _back.clamp(0, periods.length - 1);
    final window = periods[periods.length - 1 - back];
    final counted = between(store.txns, window.from, window.to).where((t) => budgetCounts(b, t)).toList();
    final spent = sumOf(counted, TxnKind.expense), left = b.limit - spent;
    int days(DateTime from, DateTime to) => to.difference(from).inHours ~/ 24 + 1;
    final open = window.to.year == 9999;
    final running = !today.isBefore(window.from) && !today.isAfter(window.to);
    final passed = today.isBefore(window.from) ? 0 : days(window.from, today.isAfter(window.to) ? window.to : today);
    final remaining = running && !open ? days(today, window.to) : 0;
    int rupees(int paise) => paise ~/ 100 * 100;
    final series = budgetSeries(counted, window, today);
    final parts = <String, Map<String, int>>{};
    for (final t in counted) {
      final subs = parts[t.category] ??= {};
      subs[t.sub] = (subs[t.sub] ?? 0) + t.amount;
    }
    int total(Map<String, int> m) => m.values.fold(0, (a, v) => a + v);
    final ordered = parts.entries.toList()..sort((x, y) => total(y.value) - total(x.value));
    Widget stat(String value, String label) => Expanded(
          child: Column(children: [
            FittedBox(child: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
            Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: s.mute)),
          ]),
        );
    final filters = [
      if (b.categories.isEmpty) 'All categories' else ...b.categories.map((e) => e.replaceFirst('/', ' › ')),
      if (b.accounts.isNotEmpty) ...b.accounts.map((a) => store.account(a)?.label ?? 'Deleted account'),
    ];
    return HeroPage(
      header: [
        Row(children: [
          IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
          Expanded(child: Text(b.name, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          IconButton(tooltip: 'Edit budget', onPressed: () => push(context, BudgetForm(budget: b)), icon: const Icon(Icons.edit_rounded)),
        ]),
        Row(children: [
          IconButton(tooltip: 'Earlier period', onPressed: back < periods.length - 1 ? () => setState(() => _back = back + 1) : null, icon: const Icon(Icons.chevron_left_rounded)),
          Expanded(child: Text(open ? 'From ${dayText(window.from)}' : '${shortDate(window.from)} – ${dayText(window.to)}', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: s.heroMute))),
          IconButton(tooltip: 'Later period', onPressed: back > 0 ? () => setState(() => _back = back - 1) : null, icon: const Icon(Icons.chevron_right_rounded)),
        ]),
        Center(child: Amount(left.abs(), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700))),
        Center(child: Text(left < 0 ? 'over ${money(b.limit)}' : 'left of ${money(b.limit)}', style: TextStyle(fontSize: 12, color: s.heroMute))),
        const SizedBox(height: 14),
        Meter(b.limit > 0 ? spent / b.limit : 0, color: left < 0 ? s.bad : s.b, track: s.onHero.withValues(alpha: 0.2)),
      ],
      children: [
        Row(children: [
          stat(money(spent), 'spent'),
          stat(money(passed > 0 ? rupees(spent ~/ passed) : 0), 'a day so far'),
          stat(money(left > 0 && remaining > 0 ? rupees(left ~/ remaining) : 0), 'a day from now'),
        ]),
        if (series.values.length > 1) ...[
          const Heading('Trend'),
          SizedBox(height: 140, child: Grow((t) => CustomPaint(painter: _Growth(series.values, series.actual, b.limit, s, t), size: Size.infinite))),
          Text(running ? 'Forecast ${money(rupees(series.values.last))} by ${shortDate(series.days.last)}' : 'Ended at ${money(series.values.last)}', style: TextStyle(fontSize: 12, color: s.mute)),
        ],
        const Heading('Counts'),
        Wrap(spacing: 6, runSpacing: 6, children: [for (final f in filters) Chip(label: Text(f), shape: const StadiumBorder(), backgroundColor: s.soft, side: BorderSide(color: s.line))]),
        if (ordered.isNotEmpty) const Heading('Where it went'),
        for (final e in ordered) ...[
          Item(icon: categoryNamed(e.key, TxnKind.expense).iconFor(''), tint: tintOf(s, e.key), title: e.key, value: money(total(e.value)), progress: spent > 0 ? total(e.value) / spent : 0),
          for (final x in e.value.entries.where((x) => x.key.isNotEmpty))
            Padding(
              padding: const EdgeInsets.fromLTRB(60, 2, 6, 6),
              child: Row(children: [
                Expanded(child: Text(x.key, style: TextStyle(fontSize: 13, color: s.mute))),
                Text(money(x.value), style: TextStyle(fontSize: 13, color: s.mute)),
              ]),
            ),
        ],
        const Heading('Entries'),
        if (counted.isEmpty) Text('Nothing spent in this period.', style: TextStyle(color: s.mute)),
        for (final t in counted.take(200)) txnItem(context, t, boxed: true, onTap: () => addEntry(context, existing: t)),
      ],
    );
  }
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
      action: 'Save',
      onAction: save,
      bottom: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton('Save', onTap: save)),
      children: [
        TextField(controller: _name, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Name')),
        const SizedBox(height: 12),
        TextField(controller: _limit, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount')),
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
        const Heading('Icon'),
        IconGrid(_icon, onPick: (i) => setState(() => _icon = i)),
        if (b != null)
          TextButton(
            onPressed: () async {
              if (!await confirm(context, 'Delete ${b.name}?', 'Delete') || !context.mounted) return;
              final navigator = Navigator.of(context);
              if (await guard(context, () => store.deleteBudget(b.id))) navigator.popUntil((r) => r.isFirst);
            },
            child: Text('Delete budget', style: TextStyle(color: s.bad)),
          ),
      ],
    );
  }
}
