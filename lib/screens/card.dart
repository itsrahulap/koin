import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../ui.dart';
import 'accounts.dart';
import 'add.dart';
import 'home.dart';

void payCard(BuildContext context, Account card, CardStatus status) {
  final banks = [...group(context.store, AccountType.bank), ...group(context.store, AccountType.cash)];
  if (banks.isEmpty) return toast(context, 'Add a bank or cash first');
  final owed = status.billed > 0 ? status.billed : status.outstanding;
  addEntry(context, kind: TxnKind.transfer, from: banks.first.id, to: card.id, amount: owed > 0 ? owed : null);
}

Future<void> editDue(BuildContext context, Account card, CardStatus status) async {
  var value = status.billed > 0 ? plain(status.billed) : '';
  final entered = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Amount due for ${card.label}'),
      content: TextFormField(initialValue: value, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: moneyInput, onChanged: (v) => value = v, decoration: const InputDecoration(prefixText: '₹ ')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(c, value), child: const Text('Save')),
      ],
    ),
  );
  if (entered == null || !context.mounted) return;
  final amount = parseMoney(entered);
  if (amount == null || amount < 0) return toast(context, 'Enter a valid amount');
  final spent = status.outstanding > 0 ? status.outstanding : 0;
  if (amount > spent && !(await confirm(context, 'That is more than the ${money(spent)} spent on ${card.label}. Save anyway?', 'Save') && context.mounted)) return;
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
    final cards = group(store, AccountType.card);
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
          Expanded(child: Text('Spent ${money(-groupTotal(store, AccountType.card))}', textAlign: TextAlign.center)),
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
    final next = dayInMonth(status.statementDate.year, status.statementDate.month + 1, card.statementDay);
    final used = card.limit > 0 ? status.outstanding / card.limit : 0.0;
    final due = status.billed > 0;

    Widget half(Color color, String title, int amount, Widget foot) => Expanded(
          child: Tile(
            color: color,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
              SizedBox(height: tall(context, 34), child: FittedBox(child: Text(money(amount), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)))),
              const SizedBox(height: 8),
              SizedBox(height: tall(context, 36), child: Align(alignment: Alignment.centerLeft, child: foot)),
            ]),
          ),
        );

    return Sheet(
      title: card.label,
      action: 'Edit card',
      actionIcon: Icons.edit_rounded,
      onAction: () => push(context, AccountForm(account: card)),
      bottom: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton('Add spend', onTap: () => addEntry(context, from: card.id))),
      children: [
        Tile(
          color: s.hero,
          padding: const EdgeInsets.all(20),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: s.onHero),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(card.last4.isEmpty ? card.label : '${card.label} •••• ${card.last4}', maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 10),
              Amount(-status.outstanding, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800)),
              if (card.limit > 0) ...[
                const SizedBox(height: 12),
                Meter(used, color: s.onHero == Colors.white ? s.b : s.ink, track: s.onHero.withValues(alpha: 0.2)),
                const SizedBox(height: 6),
                Text('${(used * 100).clamp(0, 999).round()}% of ${money(card.limit)} used', style: TextStyle(fontSize: 12, color: s.heroMute)),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Row(spacing: 10, children: [
          half(s.a, due ? '${status.dueDate.isBefore(today) ? 'Overdue since' : 'Pay by'} ${shortDate(status.dueDate)}' : 'Nothing due', status.billed,
              FilledButton(style: FilledButton.styleFrom(backgroundColor: s.btn, foregroundColor: s.onBtn), onPressed: () => payCard(context, card, status), child: const Text('Pay'))),
          half(s.d, 'Next bill ${shortDate(next)}', status.unbilled > 0 ? status.unbilled : 0, const Text('Still adding up', style: TextStyle(fontSize: 12))),
        ]),
        const Heading('Where it went'),
        Breakdown(byCategory(cycle)),
        const SizedBox(height: 8),
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, alignment: WrapAlignment.spaceBetween, children: [
          if (due && !status.confirmed)
            TextButton(onPressed: () => guard(context, () => store.saveAccount(card.billed(status.billed + status.paidSince, status.statementDate))), child: const Text('Amount is right')),
          TextButton(onPressed: () => editDue(context, card, status), child: Text(due ? 'Amount looks wrong? Edit  ›' : 'Set amount due  ›')),
        ]),
        if (cycle.isNotEmpty) const Heading('Since the last bill'),
        for (final t in cycle) txnItem(context, t, onTap: () => addEntry(context, existing: t)),
      ],
    );
  }
}
