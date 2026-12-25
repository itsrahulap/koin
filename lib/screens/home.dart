import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../period.dart';
import '../ui.dart';
import 'accounts.dart';
import 'activity.dart';
import 'bills.dart';
import 'card.dart';
import 'categories.dart';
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
    Widget total(AccountType type, Color tint) => Expanded(
          child: Tile(
            color: tint,
            padding: const EdgeInsets.all(12),
            onTap: () => push(context, const BanksScreen()),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(sourceIcon(type), color: onTint),
              const SizedBox(height: 14),
              Text('${type == AccountType.card ? 'Card' : sourceName(type)} · ${group(store, type).length}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
              FittedBox(child: Amount(groupTotal(store, type), compact: true, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
            ]),
          ),
        );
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
        Row(spacing: 8, children: [total(AccountType.bank, s.a), total(AccountType.cash, s.b), total(AccountType.card, s.d)]),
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
        Heading('Categories', more: 'All  ›', onMore: () => push(context, const CategoriesScreen())),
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
          for (final t in recent) txnItem(context, t),
        ],
      ],
    );
  }
}
