import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../period.dart';
import '../ui.dart';
import 'card.dart';

Future<bool> confirmPay(BuildContext context, Bill bill) async {
  final store = context.store;
  final today = dateOnly(DateTime.now());
  final last = between(store.txns, DateTime(today.year, today.month, today.day - 27 * bill.everyMonths), today).where((t) => t.kind == TxnKind.expense && t.note == bill.name).firstOrNull;
  final again = last == null ? '' : 'Already paid on ${shortDate(last.date)}. ';
  final from = store.account(bill.accountId);
  if (from == null) {
    toast(context, 'Pick an account for this bill first');
    return false;
  }
  final problem = shortfall(from, balanceNow(from, store.txns), bill.amount);
  final warning = problem == null ? '' : ' $problem';
  var value = plain(bill.amount);
  final pay = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('${again}Pay ${bill.name} from ${from.label}?$warning'),
      content: TextFormField(initialValue: value, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: moneyInput, onChanged: (v) => value = v, decoration: const InputDecoration(prefixText: '₹ ', labelText: 'Amount paid')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Pay')),
      ],
    ),
  );
  if (pay != true || !context.mounted) return false;
  final amount = parseMoney(value) ?? 0;
  if (amount <= 0) {
    toast(context, 'Enter an amount');
    return false;
  }
  return guard(context, () => store.payBill(bill, amount: amount));
}

class BillsScreen extends StatelessWidget {
  const BillsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final today = dateOnly(DateTime.now());
    final open = store.bills.where((b) => b.paidOn == null).toList();
    final paid = store.bills.where((b) => b.paidOn != null).toList();
    final next = open.firstOrNull;
    final cardDues = [
      for (final a in store.accounts.where(isCard))
        if (cardStatus(a, store.txns, today) case final status when status.billed > 0) (a, status),
    ];
    final days = next == null ? 0 : (dateOnly(next.due).difference(today).inHours / 24).round();

    Widget item(Bill b, int i) => Item(
          boxed: true,
          icon: Icons.receipt_long_rounded,
          tint: s.tints[i % 4],
          title: b.name,
          sub: b.paidOn != null ? 'Paid ${shortDate(b.paidOn!)}' : 'Due ${shortDate(b.due)} · ${store.account(b.accountId)?.label ?? ''}',
          value: money(b.amount),
          onTap: () => push(context, BillForm(bill: b)),
        );

    return Sheet(
      title: 'Bills',
      action: 'Add bill',
      actionIcon: Icons.add_rounded,
      onAction: () => push(context, const BillForm()),
      children: [
        if (store.bills.isEmpty && cardDues.isEmpty) Text('No bills yet. Card bills show on each card.', style: TextStyle(color: s.mute)),
        if (next != null)
          Tile(
            color: s.hero,
            padding: const EdgeInsets.all(20),
            onTap: () => push(context, BillForm(bill: next)),
            child: DefaultTextStyle.merge(
              style: TextStyle(color: s.onHero),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(days < 0 ? 'Overdue by ${-days} ${days == -1 ? 'day' : 'days'}' : (days == 0 ? 'Due today' : 'Next up in $days ${days == 1 ? 'day' : 'days'}'), style: TextStyle(fontSize: 12, color: s.heroMute)),
                Text(next.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                SizedBox(height: 52, child: FittedBox(child: Text(money(next.amount), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800)))),
                const SizedBox(height: 10),
                Row(spacing: 10, children: [
                  FilledButton(style: FilledButton.styleFrom(backgroundColor: s.b, foregroundColor: onTint), onPressed: () => confirmPay(context, next), child: const Text('Pay now')),
                  if (next.everyMonths > 0)
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: s.onHero),
                      onPressed: () async {
                        if (!await confirm(context, 'Skip ${next.name} due ${shortDate(next.due)}? Nothing is paid.', 'Skip') || !context.mounted) return;
                        await guard(context, () => store.saveBill(Bill(id: next.id, name: next.name, amount: next.amount, due: nextDue(next), everyMonths: next.everyMonths, anchorDay: next.anchorDay, accountId: next.accountId, autopay: next.autopay, subscription: next.subscription)));
                      },
                      child: const Text('Skip'),
                    ),
                ]),
              ]),
            ),
          ),
        if (open.length > 1) const Heading('Then'),
        for (final (i, b) in open.skip(1).indexed) item(b, i),
        if (cardDues.isNotEmpty) const Heading('Cards'),
        for (final (i, (a, status)) in cardDues.indexed)
          Item(
            boxed: true,
            icon: Icons.credit_card_rounded,
            tint: s.tints[i % 4],
            title: a.label,
            sub: '${status.dueDate.isBefore(today) ? 'Overdue since' : 'Due'} ${shortDate(status.dueDate)}',
            value: money(status.billed),
            onTap: () => push(context, CardScreen(a.id)),
          ),
        if (paid.isNotEmpty) const Heading('Paid'),
        for (final (i, b) in paid.indexed) item(b, i),
      ],
    );
  }
}

class BillForm extends StatefulWidget {
  const BillForm({super.key, this.bill});
  final Bill? bill;
  @override
  State<BillForm> createState() => _BillFormState();
}

class _BillFormState extends State<BillForm> {
  late final _name = TextEditingController(text: widget.bill?.name ?? '');
  late final _amount = TextEditingController(text: widget.bill == null ? '' : plain(widget.bill!.amount));
  late var _due = widget.bill?.due ?? DateTime.now();
  late var _every = widget.bill?.everyMonths ?? 1;
  late String? _account = widget.bill?.accountId;
  var _paying = false;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.bill, s = context.skin, store = context.store;
    final accounts = store.accounts;
    if (accounts.isEmpty) return const Sheet(title: 'Bill', children: [Text('Add a bank first.')]);
    final account = accounts.any((a) => a.id == _account) ? _account! : accounts.first.id;
    Bill? draft() {
      final amount = parseMoney(_amount.text) ?? 0;
      if (_name.text.trim().isEmpty || amount <= 0) return null;
      return Bill(
          id: b?.id, name: _name.text.trim(), amount: amount, due: _due, everyMonths: _every,
          anchorDay: b != null && b.due == _due ? b.anchorDay : _due.day, accountId: account, autopay: b?.autopay ?? false, subscription: b?.subscription ?? false, paidOn: _every > 0 ? null : b?.paidOn);
    }

    Future<void> save() async {
      final next = draft();
      if (next == null) return toast(context, 'Enter a name and an amount');
      if (await guard(context, () => store.saveBill(next)) && context.mounted) Navigator.pop(context);
    }

    Future<void> remove() async {
      if (!await confirm(context, 'Delete ${b!.name}?', 'Delete') || !context.mounted) return;
      if (await guard(context, () => store.deleteBill(b.id)) && context.mounted) Navigator.pop(context);
    }

    final repeats = [0, 1, 12, if (![0, 1, 12].contains(b?.everyMonths ?? 1)) b!.everyMonths];
    return Sheet(title: b == null ? 'New bill' : 'Edit bill', bottom: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: Column(mainAxisSize: MainAxisSize.min, children: [
      if (b != null && b.paidOn == null) ...[
        BigButton('Pay now', fill: s.b, ink: onTint, onTap: () async {
          final next = draft();
          if (next == null) return toast(context, 'Enter a name and an amount');
          if (_paying) return;
          _paying = true;
          if (await confirmPay(context, next) && context.mounted) Navigator.pop(context);
          _paying = false;
        }),
        const SizedBox(height: 8),
      ],
      BigButton('Save', onTap: save),
    ])), onDelete: b == null ? null : remove, children: [
      TextField(
        controller: _amount,
        textAlign: TextAlign.center,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: moneyInput,
        style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800),
        decoration: const InputDecoration(hintText: '₹0', filled: false, border: InputBorder.none),
      ),
      TextField(controller: _name, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Name')),
      const Heading('Repeats'),
      Chips([for (final m in repeats) switch (m) { 0 => 'Once', 1 => 'Monthly', 12 => 'Yearly', _ => 'Every $m months' }], selected: {repeats.indexOf(_every)}, onPick: (i) => setState(() => _every = repeats[i])),
      const SizedBox(height: 16),
      PickRow(icon: Icons.calendar_today_rounded, tint: s.d, label: 'Next due', value: dayText(_due), onTap: () async {
        final picked = await showDatePicker(context: context, initialDate: _due, firstDate: DateTime(2000), lastDate: DateTime(2100));
        if (picked != null && mounted) setState(() => _due = picked);
      }),
      const Heading('Paid from'),
      Chips([for (final a in accounts) a.label], selected: {accounts.indexWhere((a) => a.id == account)}, tint: s.a, onPick: (i) => setState(() => _account = accounts[i].id)),
    ]);
  }
}
