import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../period.dart';
import '../ui.dart';
import 'accounts.dart';
import 'activity.dart';
import 'add.dart';
import 'bills.dart';
import 'card.dart';
import 'insights.dart';
import 'settings.dart';

Widget txnItem(BuildContext context, Txn t, {bool boxed = false, VoidCallback? onTap}) {
  final s = context.skin, store = context.store;
  final from = store.account(t.accountId)?.label ?? '', to = store.account(t.toAccountId)?.label ?? '';
  final transfer = t.kind == TxnKind.transfer;
  final category = categoryNamed(t.category, t.kind);
  return Item(
    icon: transfer ? Icons.swap_horiz_rounded : category.iconFor(t.sub),
    tint: transfer ? s.d : tintOf(s, t.category),
    title: transfer ? 'Transfer' : (t.sub.isEmpty ? t.category : t.sub),
    sub: transfer ? '$from → $to' : [if (t.sub.isNotEmpty) t.category, from, if (t.note.isNotEmpty) t.note].join(' · '),
    value: t.kind == TxnKind.income ? '+ ${money(t.amount)}' : (transfer ? money(t.amount) : money(-t.amount)),
    color: t.kind == TxnKind.income ? s.good : null,
    boxed: boxed,
    onTap: onTap,
  );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final today = dateOnly(DateTime.now());
    final month = inMonth(store.txns, today).toList();
    final spent = sumOf(month, TxnKind.expense);
    final last = DateTime(today.year, today.month - 1);
    final old = inMonth(store.txns, last).toList();
    final before = sumOf(old.where((t) => t.date.day <= today.day), TxnKind.expense);
    final cards = group(store, AccountType.card);
    final categories = byCategory(month);
    final due = <(IconData, String, int, DateTime, Widget)>[
      for (final a in cards)
        if (cardStatus(a, store.txns, today) case final status when status.billed > 0) (Icons.credit_card_rounded, a.label, status.billed, status.dueDate, CardScreen(a.id)),
      for (final b in store.bills)
        if (b.paidOn == null && b.due.difference(today).inDays <= 30) (Icons.receipt_long_rounded, b.name, b.amount, b.due, BillForm(bill: b)),
    ]..sort((a, b) => a.$4.compareTo(b.$4));
    final recent = store.txns.take(5).toList();
    return HeroPage(
      header: [
        Row(children: [
          Expanded(child: Text(monthNames[today.month - 1], style: const TextStyle(fontSize: 14))),
          IconButton(tooltip: 'Settings', onPressed: () => push(context, const SettingsScreen()), icon: const Icon(Icons.settings_rounded)),
        ]),
        const Text('Okay, you spent', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Amount(spent, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700))),
        Text(before == 0 ? '${month.length} ${month.length == 1 ? 'entry' : 'entries'} this month' : '${money((spent - before).abs())} ${spent > before ? 'more' : 'less'} than by this day last month', style: TextStyle(fontSize: 12, color: s.heroMute)),
        const SizedBox(height: 14),
        Material(
          color: s.onHero.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => push(context, const ActivityScreen(search: true)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [Icon(Icons.search_rounded, size: 20, color: s.heroMute), const SizedBox(width: 10), Expanded(child: Text('Search by note or category', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: s.heroMute)))]),
            ),
          ),
        ),
      ],
      children: [
        const _MoneyCards(),
        Heading('This month', more: 'All  ›', onMore: () => push(context, const ActivityScreen())),
        _MonthChart(month: today, now: _running(month, today.day), before: _running(old, DateTime(today.year, today.month, 0).day)),
        if (due.isNotEmpty) ...[
          Heading('Bills', more: 'All  ›', onMore: () => push(context, const BillsScreen())),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(spacing: 10, children: [
              for (final (i, (icon, name, amount, date, screen)) in due.indexed)
                Tile(
                  color: s.tints[i % 4],
                  width: 116,
                  onTap: () => push(context, screen),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(icon, color: onTint),
                    const SizedBox(height: 12),
                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                    FittedBox(child: Text(money(amount), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                    Text(date.isBefore(today) ? 'Overdue' : 'Due ${shortDate(date)}', style: const TextStyle(fontSize: 11)),
                  ]),
                ),
            ]),
          ),
        ],
        Heading('Categories', more: 'All  ›', onMore: () => push(context, const InsightsScreen())),
        if (categories.isEmpty)
          Text('Nothing spent this month yet. Tap + to add a spend.', style: TextStyle(color: s.mute))
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(spacing: 10, children: [
              for (final e in categories.entries)
                Tile(
                  color: tintOf(s, e.key),
                  width: 116,
                  onTap: () => push(context, CategoryDetailScreen(e.key)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    IconBox(categoryNamed(e.key, TxnKind.expense).iconFor(''), color: Colors.white, size: 36),
                    const SizedBox(height: 26),
                    Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(money(e.value), style: const TextStyle(fontSize: 12)),
                  ]),
                ),
            ]),
          ),
        if (recent.isNotEmpty) ...[
          const Heading('Recent'),
          for (final t in recent) txnItem(context, t, onTap: () => addEntry(context, existing: t)),
        ],
      ],
    );
  }
}

class _MoneyCards extends StatefulWidget {
  const _MoneyCards();
  @override
  State<_MoneyCards> createState() => _MoneyCardsState();
}

class _MoneyCardsState extends State<_MoneyCards> {
  final _pages = PageController(viewportFraction: 0.86);
  var _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final bank = groupTotal(store, AccountType.bank), cash = groupTotal(store, AccountType.cash);
    final cards = group(store, AccountType.card).length;
    Widget card(Color color, Color ink, String title, int value, String sub, Widget screen) => Padding(
          padding: const EdgeInsets.only(right: 10),
          child: Tile(
            color: color,
            padding: const EdgeInsets.all(18),
            onTap: () => push(context, screen),
            child: DefaultTextStyle.merge(
              style: TextStyle(color: ink),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(title, style: const TextStyle(fontSize: 12)),
                SizedBox(height: 40, child: FittedBox(child: Amount(value, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)))),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
              ]),
            ),
          ),
        );
    return Column(children: [
      SizedBox(
        height: 130,
        child: PageView(controller: _pages, padEnds: false, onPageChanged: (i) => setState(() => _page = i), children: [
          card(s.hero, s.onHero, 'All money', bank + cash, 'Bank ${money(bank)} · Cash ${money(cash)}', const BanksScreen()),
          card(s.a, onTint, 'Cards', groupTotal(store, AccountType.card), '$cards ${cards == 1 ? 'card' : 'cards'}', cards == 0 ? const BanksScreen() : const CardStackScreen()),
        ]),
      ),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 6, children: [
        for (var i = 0; i < 2; i++) CircleAvatar(radius: 3.5, backgroundColor: i == _page ? s.good : s.line),
      ]),
    ]);
  }
}

List<int> _running(List<Txn> txns, int days) {
  var sum = 0;
  return [for (var day = 1; day <= days; day++) sum += sumOf(txns.where((t) => t.date.day == day), TxnKind.expense)];
}

class _MonthChart extends StatefulWidget {
  const _MonthChart({required this.month, required this.now, required this.before});
  final DateTime month;
  final List<int> now, before;
  @override
  State<_MonthChart> createState() => _MonthChartState();
}

class _MonthChartState extends State<_MonthChart> {
  int? _day;

  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    final now = widget.now, before = widget.before;
    final month = monthNames[widget.month.month - 1], last = monthNames[(widget.month.month + 10) % 12];
    final compare = before.isNotEmpty && before.last > 0;
    final days = math.max(DateTime(widget.month.year, widget.month.month + 1, 0).day, compare ? before.length : 0);
    final day = _day == null ? null : math.min(_day!, now.length);
    Widget total(String title, int value, Color color, CrossAxisAlignment align) => Expanded(
          child: Column(crossAxisAlignment: align, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: s.mute)),
            Text(money(value), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
          ]),
        );
    return Tile(
      color: s.soft,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Stack(clipBehavior: Clip.none, children: [
          Visibility(
            visible: day == null,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Row(children: [
              total(month, now.last, s.good, CrossAxisAlignment.start),
              if (compare) total('$last, full month', before.last, s.mute, CrossAxisAlignment.end),
            ]),
          ),
          if (day != null)
            Positioned.fill(
              child: OverflowBox(
                minWidth: 0,
                minHeight: 0,
                maxHeight: double.infinity,
                alignment: Alignment((day - 1) / (days - 1) * 2 - 1, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: s.hero, borderRadius: BorderRadius.circular(12)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${shortDate(DateTime(widget.month.year, widget.month.month, day))} · ${money(now[day - 1] - (day > 1 ? now[day - 2] : 0))} that day', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: s.onHero)),
                    Text('${money(now[day - 1])} so far${compare ? ' · $last ${money(before[math.min(day, before.length) - 1])}' : ''}', style: TextStyle(fontSize: 10, color: s.heroMute)),
                  ]),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 4),
        LayoutBuilder(builder: (context, box) {
          void pick(Offset at) => setState(() => _day = (at.dx / box.maxWidth * (days - 1)).round().clamp(0, now.length - 1) + 1);
          void release() => setState(() => _day = null);
          return Semantics(
            label: 'Spending this month, ${money(now.last)}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => pick(d.localPosition),
              onTapUp: (_) => release(),
              onTapCancel: release,
              onHorizontalDragStart: (d) => pick(d.localPosition),
              onHorizontalDragUpdate: (d) => pick(d.localPosition),
              onHorizontalDragEnd: (_) => release(),
              onHorizontalDragCancel: release,
              child: SizedBox(height: 90, child: Grow((t) => CustomPaint(painter: _MonthPainter(now, compare ? before : const [], days, day, s.good, s.mute, t)))),
            ),
          );
        }),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final d in [1, days]) Text('$d', style: TextStyle(fontSize: 11, color: s.mute)),
        ]),
      ]),
    );
  }
}

class _MonthPainter extends CustomPainter {
  _MonthPainter(this.now, this.before, this.days, this.day, this.color, this.mute, this.grow);
  final List<int> now, before;
  final int days;
  final int? day;
  final Color color, mute;
  final double grow;

  @override
  void paint(Canvas canvas, Size size) {
    final high = math.max(1, math.max(now.last, before.isEmpty ? 0 : before.last));
    Offset at(List<int> values, int i) => Offset(size.width * i / (days - 1), size.height - 2 - (size.height - 8) * values[i] * grow / high);
    Path path(List<int> values) {
      final line = Path()..moveTo(at(values, 0).dx, at(values, 0).dy);
      for (var i = 1; i < values.length; i++) {
        final a = at(values, i - 1), b = at(values, i), mid = (a.dx + b.dx) / 2;
        line.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
      }
      return line;
    }

    Paint stroke(Color c, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = c;

    if (before.isNotEmpty) {
      for (final part in path(before).computeMetrics()) {
        for (var d = 0.0; d < part.length; d += 9) {
          canvas.drawPath(part.extractPath(d, d + 4), stroke(mute.withValues(alpha: 0.6), 1.5));
        }
      }
    }
    final line = path(now), end = at(now, now.length - 1);
    final area = Path.from(line)
      ..lineTo(end.dx, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0)]).createShader(Offset.zero & size));
    canvas.drawPath(line, stroke(color, 2.5));
    final mark = day == null ? end : at(now, day! - 1);
    if (day != null) canvas.drawLine(Offset(mark.dx, 0), Offset(mark.dx, size.height), stroke(mute, 1));
    canvas.drawCircle(mark, 5, Paint()..color = Colors.white);
    canvas.drawCircle(mark, 3.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MonthPainter old) => true;
}
