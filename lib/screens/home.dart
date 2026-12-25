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
    final before = sumOf(inMonth(store.txns, DateTime(today.year, today.month - 1)), TxnKind.expense);
    final cards = group(store, AccountType.card);
    final categories = byCategory(month);
    final due = <(IconData, String, int, DateTime, Widget)>[
      for (final a in cards)
        if (cardStatus(a, store.txns, today) case final status when status.billed > 0) (Icons.credit_card_rounded, a.label, status.billed, status.dueDate, CardScreen(a.id)),
      for (final b in store.bills)
        if (b.paidOn == null && b.due.difference(today).inDays <= 30) (Icons.receipt_long_rounded, b.name, b.amount, b.due, BillForm(bill: b)),
    ]..sort((a, b) => a.$4.compareTo(b.$4));
    final recent = store.txns.take(5).toList();
    var sum = 0;
    final running = [for (var day = 1; day <= today.day; day++) sum += sumOf(month.where((t) => t.date.day == day), TxnKind.expense)];
    return HeroPage(
      header: [
        Row(children: [
          Expanded(child: Text(monthNames[today.month - 1], style: const TextStyle(fontSize: 14))),
          IconButton(tooltip: 'Settings', onPressed: () => push(context, const SettingsScreen()), icon: const Icon(Icons.settings_rounded)),
        ]),
        const Text('Okay, you spent', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Amount(spent, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700))),
        Text(before == 0 ? '${month.length} ${month.length == 1 ? 'entry' : 'entries'} this month' : '${money((spent - before).abs())} ${spent > before ? 'more' : 'less'} than last month', style: TextStyle(fontSize: 12, color: s.heroMute)),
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
        const Heading('This month'),
        Tile(
          color: s.soft,
          onTap: () => push(context, const ActivityScreen()),
          child: Column(children: [
            Spark(running, color: s.good, height: 90),
            const SizedBox(height: 6),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (final d in [DateTime(today.year, today.month), today]) Text(shortDate(d), style: TextStyle(fontSize: 11, color: s.mute)),
            ]),
          ]),
        ),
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
