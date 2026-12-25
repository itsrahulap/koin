import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../ui.dart';
import 'accounts.dart';
import 'add.dart';
import 'home.dart';

Future<void> markPaid(BuildContext context, Account card, CardStatus status) => guard(context, () => context.store.saveAccount(card.paid(status.statementDate)));

void payCard(BuildContext context, Account card, CardStatus status) {
  final banks = group(context.store, false);
  if (banks.isEmpty) return toast(context, 'Add a bank first');
  final owed = status.billed > 0 ? status.billed : status.outstanding;
  addEntry(context, kind: TxnKind.transfer, from: banks.first.id, to: card.id, amount: owed > 0 ? owed : null);
}

Future<void> editDue(BuildContext context, Account card, CardStatus status) async {
  var value = status.billed > 0 ? plain(status.billed) : '';
  final entered = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Amount due for ${card.label}'),
      content: TextFormField(initialValue: value, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (v) => value = v, decoration: const InputDecoration(prefixText: '₹ ')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(c, value), child: const Text('Save')),
      ],
    ),
  );
  if (entered == null || !context.mounted) return;
  final amount = parseMoney(entered);
  if (amount == null || amount < 0) return toast(context, 'Enter a valid amount');
  await guard(context, () => context.store.saveAccount(card.billed(amount + status.paidSince, status.statementDate)));
}

class DueCheck extends StatelessWidget {
  const DueCheck(this.card, this.status, {super.key});
  final Account card;
  final CardStatus status;
  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    final due = status.billed > 0;
    final ask = due && !status.confirmed;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: s.soft, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(due ? 'Due ${shortDate(status.dueDate)}' : 'Nothing due', style: TextStyle(color: s.mute))),
          Text(money(status.billed), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 10),
        if (ask) ...[
          const Text('Is this the right amount?', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(spacing: 10, children: [
            Expanded(child: FilledButton(onPressed: () => guard(context, () => context.store.saveAccount(card.billed(status.billed + status.paidSince, status.statementDate))), child: const Text('Yes, it is'))),
            Expanded(child: OutlinedButton(onPressed: () => editDue(context, card, status), child: const Text('Edit'))),
          ]),
        ] else
          Row(children: [
            if (due) ...[Icon(Icons.check_circle_rounded, size: 18, color: s.good), const SizedBox(width: 6), const Expanded(child: Text('Confirmed'))] else const Spacer(),
            TextButton(onPressed: () => editDue(context, card, status), child: Text(due ? 'Edit' : 'Set amount')),
          ]),
      ]),
    );
  }
}

class CardStackScreen extends StatefulWidget {
  const CardStackScreen({super.key});
  @override
  State<CardStackScreen> createState() => _CardStackScreenState();
}

class _CardStackScreenState extends State<CardStackScreen> {
  final _pages = PageController(viewportFraction: 0.86);
  var _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final cards = group(store, true);
    if (cards.isEmpty) {
      return Sheet(title: 'Credit cards', children: [
        const Text('No cards yet.'),
        const SizedBox(height: 16),
        BigButton('Add card', onTap: () => push(context, const AccountForm(type: AccountType.card))),
      ]);
    }
    final index = _index < cards.length ? _index : 0;
    final card = cards[index];
    final status = cardStatus(card, store.txns, DateTime.now());
    Widget action(IconData icon, String label, VoidCallback? onTap, {bool main = false}) => Expanded(child: Column(children: [
          IconButton(
            tooltip: label,
            onPressed: onTap,
            style: IconButton.styleFrom(backgroundColor: main ? s.btn : s.soft, foregroundColor: main ? s.onBtn : s.ink, fixedSize: Size.square(main ? 72 : 56), elevation: 6, shadowColor: Colors.black38),
            icon: Icon(icon),
          ),
          Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: s.mute)),
        ]));
    return HeroPage(
      header: [
        Row(children: [
          IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
          Expanded(child: Text('Spent ${money(-groupTotal(store, true))}', textAlign: TextAlign.center)),
          IconButton(tooltip: 'Add card', onPressed: () => push(context, const AccountForm(type: AccountType.card)), icon: const Icon(Icons.add_rounded)),
        ]),
        SizedBox(
          height: 380,
          child: PageView(controller: _pages, onPageChanged: (i) => setState(() => _index = i), children: [
            for (final (i, c) in cards.indexed)
              AnimatedBuilder(
                animation: _pages,
                builder: (_, child) {
                  final off = (_pages.position.haveDimensions ? _pages.page! - i : (_index - i).toDouble()).clamp(-1.0, 1.0);
                  return Transform.rotate(angle: -off * 0.12, child: Transform.scale(scale: 1 - off.abs() * 0.14, child: child));
                },
                child: Padding(
                padding: const EdgeInsets.all(12),
                child: Stack(fit: StackFit.expand, children: [
                  Transform.rotate(angle: 0.08, child: DecoratedBox(decoration: BoxDecoration(color: s.tints[(i + 2) % 4], borderRadius: BorderRadius.circular(26)))),
                  Transform.rotate(
                    angle: -0.06,
                    child: Tile(
                      color: s.tints[i % 4],
                      onTap: () => push(context, CardScreen(c.id)),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(children: [
                            const Icon(Icons.credit_card_rounded, size: 72, color: onTint),
                            const SizedBox(height: 20),
                            Text(c.label, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                            Amount(balanceNow(c, store.txns), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700)),
                            Text(() {
                              final x = cardStatus(c, store.txns, DateTime.now());
                              return x.billed > 0 ? '${money(x.billed)} due ${shortDate(x.dueDate)}' : 'Nothing due';
                            }()),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ]),
              )),
          ]),
        ),
      ],
      children: [
        DueCheck(card, status),
        const SizedBox(height: 22),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          action(Icons.check_rounded, 'Mark paid', status.billed > 0 ? () => markPaid(context, card, status) : null),
          action(Icons.account_balance_wallet_rounded, 'Pay now', () => payCard(context, card, status), main: true),
          action(Icons.add_rounded, 'Add spend', () => addEntry(context, from: card.id)),
        ]),
      ],
    );
  }
}

class CardScreen extends StatelessWidget {
  const CardScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final card = store.account(id);
    if (card == null) return const Sheet(title: 'Card', children: [Text('This card was deleted.')]);
    final today = dateOnly(DateTime.now());
    final status = cardStatus(card, store.txns, today);
    final cycle = store.txns.where((t) => (t.accountId == id || t.toAccountId == id) && dateOnly(t.date).isAfter(status.statementDate)).toList();
    final parts = byCategory(cycle);
    final left = status.dueDate.difference(today).inDays;
    Widget stat(IconData icon, String value, String label) => Expanded(
          child: Column(children: [
            Icon(icon, color: s.mute),
            const SizedBox(height: 6),
            FittedBox(child: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
            Text(label, style: TextStyle(fontSize: 12, color: s.mute)),
          ]),
        );
    return HeroPage(
      header: [
        Row(children: [
          IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
          const Spacer(),
          IconButton(tooltip: 'Edit card', onPressed: () => push(context, AccountForm(account: card)), icon: const Icon(Icons.edit_rounded)),
        ]),
        Row(children: [
          Container(
            width: 96,
            height: 132,
            decoration: BoxDecoration(color: s.a, borderRadius: BorderRadius.circular(18)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.credit_card_rounded, size: 44, color: onTint),
              if (card.last4.isNotEmpty) Text('•••• ${card.last4}', style: const TextStyle(fontSize: 11, color: onTint)),
            ]),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(card.label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              Text('Bill on ${card.statementDay} · due on ${card.dueDay}', style: TextStyle(fontSize: 12, color: s.heroMute)),
              if (card.limit > 0) Text('${money(card.limit - status.outstanding)} available', style: TextStyle(fontSize: 12, color: s.heroMute)),
            ]),
          ),
        ]),
      ],
      bottom: Material(
        color: s.hero,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(status.billed > 0 ? 'Bill ${money(status.billed)}' : 'Nothing due', style: TextStyle(color: s.onHero, fontWeight: FontWeight.w600)),
                  if (status.billed > 0) Text('Due ${shortDate(status.dueDate)}', style: TextStyle(fontSize: 12, color: s.heroMute)),
                ]),
              ),
              if (status.billed > 0) IconButton(tooltip: 'Mark paid', onPressed: () => markPaid(context, card, status), icon: Icon(Icons.check_circle_outline_rounded, color: s.onHero)),
              FilledButton(style: FilledButton.styleFrom(backgroundColor: s.b, foregroundColor: onTint), onPressed: () => payCard(context, card, status), child: const Text('Pay')),
            ]),
          ),
        ),
      ),
      children: [
        DueCheck(card, status),
        const SizedBox(height: 18),
        Row(children: [
          stat(Icons.credit_card_rounded, money(status.outstanding), 'Spent'),
          stat(Icons.calendar_today_rounded, status.billed > 0 ? '$left' : '–', 'Days left'),
        ]),
        const Heading('Since the last bill'),
        if (parts.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
              for (final e in parts.entries)
                Tile(
                  color: tintOf(s, e.key),
                  width: 108,
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 18),
                  child: Center(
                    child: Column(children: [
                      Icon(categoryNamed(e.key, TxnKind.expense).iconFor(''), color: onTint),
                      const SizedBox(height: 10),
                      Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                      FittedBox(child: Text(money(e.value), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                    ]),
                  ),
                ),
            ]),
          ),
        const SizedBox(height: 10),
        if (cycle.isEmpty) Text('No entries since ${shortDate(status.statementDate)}.', style: TextStyle(color: s.mute)),
        for (final t in cycle) txnItem(context, t, onTap: () => addEntry(context, existing: t)),
      ],
    );
  }
}
