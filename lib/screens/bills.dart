import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../period.dart';
import '../ui.dart';

class BillsScreen extends StatelessWidget {
  const BillsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    return Sheet(
      title: 'Bills',
      action: '+ Add',
      onAction: () => push(context, const BillForm()),
      children: [
        if (store.bills.isEmpty) Text('No bills yet. Card bills show on each card.', style: TextStyle(color: s.mute)),
        for (final (i, b) in store.bills.indexed)
          Item(
            boxed: true,
            icon: Icons.receipt_long_rounded,
            tint: s.tints[i % 4],
            title: b.name,
            sub: b.paidOn != null ? 'Paid ${shortDate(b.paidOn!)}' : 'Due ${shortDate(b.due)} · ${store.account(b.accountId)?.label ?? ''}',
            value: money(b.amount),
            onTap: () => push(context, BillForm(bill: b)),
          ),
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
  late var _monthly = (widget.bill?.everyMonths ?? 1) > 0;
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
          id: b?.id, name: _name.text.trim(), amount: amount, due: _due, everyMonths: _monthly ? (b != null && b.everyMonths > 0 ? b.everyMonths : 1) : 0,
          anchorDay: b != null && b.due == _due ? b.anchorDay : _due.day, accountId: account, autopay: b?.autopay ?? false, subscription: b?.subscription ?? false, paidOn: _monthly ? null : b?.paidOn);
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

    return Sheet(title: b == null ? 'New bill' : 'Edit bill', bottom: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton('Save', onTap: save)), onDelete: b == null ? null : remove, children: [
      TextField(controller: _name, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Name')),
      const SizedBox(height: 12),
      TextField(controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), inputFormatters: moneyInput, decoration: const InputDecoration(labelText: 'Amount')),
      const SizedBox(height: 12),
      TextButton.icon(
        icon: const Icon(Icons.calendar_today_rounded),
        label: Text('Due ${dayText(_due)}'),
        onPressed: () async {
          final picked = await showDatePicker(context: context, initialDate: _due, firstDate: DateTime(2000), lastDate: DateTime(2100));
          if (picked != null) setState(() => _due = picked);
        },
      ),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Repeats'), value: _monthly, onChanged: (v) => setState(() => _monthly = v)),
      const Heading('Paid from'),
      Chips([for (final a in accounts) a.label], selected: {accounts.indexWhere((a) => a.id == account)}, tint: s.a, onPick: (i) => setState(() => _account = accounts[i].id)),
      const SizedBox(height: 24),
      if (b != null && b.paidOn == null)
          TextButton(
            onPressed: () async {
              final next = draft();
              if (next == null) return toast(context, 'Enter a name and an amount');
              final today = dateOnly(DateTime.now());
              final last = between(store.txns, DateTime(today.year, today.month, today.day - 27 * next.everyMonths), today).where((t) => t.kind == TxnKind.expense && t.note == next.name).firstOrNull;
              final again = last == null ? '' : 'Already paid on ${shortDate(last.date)}. ';
              final from = store.account(next.accountId)!;
              final problem = shortfall(from, balanceNow(from, store.txns), next.amount);
              final warning = problem == null ? '' : ' $problem';
              if (_paying || !await confirm(context, '${again}Pay ${money(next.amount)} for ${next.name} from ${from.label}?$warning', 'Pay') || !context.mounted) return;
              _paying = true;
              if (await guard(context, () => store.payBill(next)) && context.mounted) Navigator.pop(context);
              _paying = false;
            },
            child: const Text('Pay now'),
          ),
    ]);
  }
}
