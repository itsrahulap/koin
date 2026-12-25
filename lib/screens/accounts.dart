import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../ui.dart';
import 'add.dart';
import 'bills.dart';
import 'card.dart';

class BanksScreen extends StatelessWidget {
  const BanksScreen({super.key, this.setup = false});
  final bool setup;

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final banks = group(store, false), cards = group(store, true);
    final first = cards.firstOrNull;
    Widget round(String label, String value, Color color, Widget child, VoidCallback onTap) => SizedBox(
          width: 84,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Column(children: [
              CircleAvatar(radius: 28, backgroundColor: color, foregroundColor: color == s.ink ? s.sheet : onTint, child: child),
              const SizedBox(height: 6),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
              Text(value, maxLines: 1, style: TextStyle(fontSize: 12, color: s.mute)),
            ]),
          ),
        );
    return Sheet(
      title: 'Banks & cards',
      bottom: setup ? Padding(padding: const EdgeInsets.all(20), child: BigButton('Done', onTap: () => Navigator.pop(context))) : null,
      children: [
        if (first != null)
          Tile(
            color: s.b,
            padding: const EdgeInsets.all(20),
            onTap: () => push(context, CardScreen(first.id)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${first.label} ★', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              const Text('Balance', style: TextStyle(fontSize: 12)),
              Amount(balanceNow(first, store.txns), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: Text(first.last4.isEmpty ? '' : '•••• ${first.last4}', style: const TextStyle(fontSize: 12))),
                const Icon(Icons.join_full_rounded, color: onTint),
              ]),
            ]),
          ),
        Heading('Banks', more: money(groupTotal(store, false))),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            round('Add', '', s.ink, const Icon(Icons.add_rounded), () => push(context, const AccountForm(type: AccountType.bank))),
            for (final (i, a) in banks.indexed)
              round(i == 0 ? '${a.label} ★' : a.label, money(balanceNow(a, store.txns)), s.tints[i % 4], Text(a.label.characters.take(2).toString().toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w700)), () => push(context, AccountForm(account: a))),
          ]),
        ),
        Heading('Credit cards', more: money(groupTotal(store, true))),
        for (final (i, a) in cards.indexed)
          Item(
            boxed: true,
            icon: Icons.credit_card_rounded,
            tint: s.tints[(i + 3) % 4],
            title: i == 0 ? '${a.label} ★' : a.label,
            sub: a.limit > 0 ? 'Limit ${money(a.limit)}' : 'No limit set',
            value: money(balanceNow(a, store.txns)),
            color: balanceNow(a, store.txns) < 0 ? s.bad : null,
            progress: a.limit > 0 ? -balanceNow(a, store.txns) / a.limit : null,
            onTap: () => push(context, CardScreen(a.id)),
          ),
        TextButton.icon(onPressed: () => push(context, const AccountForm(type: AccountType.card)), icon: const Icon(Icons.add_rounded), label: const Text('Add card')),
        if (!setup) ...[
          const Heading('Shortcuts'),
          Row(children: [
            for (final (icon, label, tap) in [
              (Icons.receipt_long_rounded, 'Pay a bill', () => push(context, const BillsScreen())),
              (Icons.swap_horiz_rounded, 'Transfer', () => addEntry(context, kind: TxnKind.transfer)),
            ])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Tile(color: s.soft, onTap: tap, child: Column(children: [Icon(icon, color: s.ink), const SizedBox(height: 6), Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))])),
                ),
              ),
          ]),
        ],
      ],
    );
  }
}

class AccountForm extends StatefulWidget {
  const AccountForm({super.key, this.account, this.type = AccountType.bank});
  final Account? account;
  final AccountType type;
  @override
  State<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<AccountForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _balance = TextEditingController(), _limit = TextEditingController(), _statement = TextEditingController(text: '1'), _due = TextEditingController(text: '5'), _last4 = TextEditingController();
  var _moved = 0;
  var _loaded = false;
  String _prefill = '';

  bool get _card => (widget.account?.type ?? widget.type) == AccountType.card;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a = widget.account;
    if (_loaded || a == null) return;
    _loaded = true;
    final current = balanceNow(a, context.store.txns);
    _moved = current - a.opening;
    _name.text = a.name;
    _balance.text = _prefill = plain(_card ? -current : current);
    _limit.text = plain(a.limit);
    _statement.text = '${a.statementDay}';
    _due.text = '${a.dueDay}';
    _last4.text = a.last4;
  }

  @override
  void dispose() {
    for (final c in [_name, _balance, _limit, _statement, _due, _last4]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final entered = parseMoney(_balance.text) ?? 0;
    final current = _card ? -(_balance.text == _prefill ? entered : entered.abs()) : entered;
    final a = widget.account;
    final next = Account(
        id: a?.id, name: _name.text.trim(), type: a?.type ?? widget.type, opening: current - _moved,
        limit: _card ? parseMoney(_limit.text) ?? 0 : 0, statementDay: _card ? int.parse(_statement.text) : 1, dueDay: _card ? int.parse(_due.text) : 1,
        last4: _last4.text.trim(), shortName: a?.shortName ?? '', icon: a?.icon, color: a?.color, paidStatement: a?.paidStatement);
    if (await guard(context, () => context.store.saveAccount(next)) && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.account, store = context.store;
    Widget field(TextEditingController c, String label, {TextInputType? keyboard, String? Function(String)? check}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(controller: c, keyboardType: keyboard, decoration: InputDecoration(labelText: label), validator: (v) => check?.call((v ?? '').trim())),
        );
    String? day(String v) => (int.tryParse(v) ?? 0) >= 1 && int.parse(v) <= 31 ? null : 'Enter 1 to 31';
    String? amount(String v) => v.isEmpty || parseMoney(v) != null ? null : 'Enter a number';
    const number = TextInputType.numberWithOptions(decimal: true, signed: true);
    final first = a != null && group(store, _card).firstOrNull?.id == a.id;
    return Sheet(
      title: '${a == null ? 'New' : 'Edit'} ${_card ? 'card' : 'bank'}',
      children: [
        Form(
          key: _form,
          child: Column(children: [
            field(_name, 'Name', check: (v) => v.isEmpty ? 'Enter a name' : null),
            field(_balance, _card ? 'Amount spent' : 'Current balance', keyboard: number, check: amount),
            if (_card) ...[
              field(_limit, 'Credit limit', keyboard: number, check: amount),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: field(_statement, 'Bill day', keyboard: TextInputType.number, check: day)),
                const SizedBox(width: 12),
                Expanded(child: field(_due, 'Due day', keyboard: TextInputType.number, check: day)),
              ]),
            ],
            field(_last4, 'Last 4 digits (optional)', keyboard: TextInputType.number),
          ]),
        ),
        BigButton('Save', onTap: _save),
        if (a != null) ...[
          const SizedBox(height: 8),
          if (!first)
            TextButton(onPressed: () async {
              final all = [for (final x in store.accounts) x.id];
              if (await guard(context, () => store.moveAccount(all.indexOf(a.id), 0)) && context.mounted) Navigator.pop(context);
            }, child: const Text('★ Make default')),
          TextButton(onPressed: () async {
            if (!await confirm(context, 'Delete ${a.label}?', 'Delete') || !context.mounted) return;
            var gone = false;
            await guard(context, () async => gone = await store.deleteAccount(a.id));
            if (!context.mounted) return;
            gone ? Navigator.popUntil(context, (r) => r.isFirst) : toast(context, 'It has entries or bills, so it cannot be deleted');
          }, child: Text('Delete', style: TextStyle(color: context.skin.bad))),
        ],
      ],
    );
  }
}
