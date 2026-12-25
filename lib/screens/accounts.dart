import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ledger.dart';
import '../models.dart';
import '../ui.dart';
import 'add.dart';
import 'bills.dart';
import 'card.dart';
import 'home.dart';

class BanksScreen extends StatelessWidget {
  const BanksScreen({super.key, this.setup = false});
  final bool setup;

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final cards = group(store, AccountType.card);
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
      title: 'Accounts',
      bottom: setup ? Padding(padding: const EdgeInsets.all(20), child: BigButton('Done', onTap: () => Navigator.pop(context))) : null,
      children: [
        if (first != null)
          Tile(
            color: s.b,
            padding: const EdgeInsets.all(20),
            onTap: () => push(context, const CardStackScreen()),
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
        for (final type in [AccountType.bank, AccountType.cash]) ...[
          Heading(type == AccountType.bank ? 'Banks' : 'Cash', more: money(groupTotal(store, type))),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (type != AccountType.cash) round('Add', '', s.ink, const Icon(Icons.add_rounded), () => push(context, AccountForm(type: type))),
              for (final (i, a) in group(store, type).indexed)
                round(i == 0 ? '${a.label} ★' : a.label, money(balanceNow(a, store.txns)), s.tints[(i + (type == AccountType.cash ? 1 : 0)) % 4],
                    type == AccountType.cash ? const Icon(Icons.payments_rounded) : Text(a.label.characters.take(2).toString().toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w700)), () => push(context, AccountForm(account: a))),
            ]),
          ),
        ],
        Heading('Credit cards', more: money(groupTotal(store, AccountType.card))),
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
  var _loaded = false;

  AccountType get _type => widget.account?.type ?? widget.type;
  bool get _card => _type == AccountType.card;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a = widget.account;
    if (_loaded || a == null) return;
    _loaded = true;
    _name.text = a.name;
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
    final a = widget.account;
    final limit = _card ? parseMoney(_limit.text) ?? 0 : 0;
    if (a == null && limit > 0 && entered.abs() > limit) {
      if (!await confirm(context, 'The amount spent is over the limit. Save anyway?', 'Save') || !mounted) return;
    }
    var next = Account(
        id: a?.id, name: _name.text.trim(), type: a?.type ?? widget.type, opening: a?.opening ?? (_card ? -entered.abs() : entered),
        limit: limit, statementDay: _card ? int.parse(_statement.text) : 1, dueDay: _card ? int.parse(_due.text) : 1,
        last4: _last4.text.trim(), shortName: a?.shortName ?? '', icon: a?.icon, color: a?.color, paidStatement: a?.paidStatement, dueAmount: a?.dueAmount, dueFor: a?.dueFor);
    if (a == null && _card) next = next.billed(0, cardStatus(next, const [], DateTime.now()).statementDate);
    if (await guard(context, () => context.store.saveAccount(next)) && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.account, store = context.store;
    const number = TextInputType.numberWithOptions(decimal: true, signed: true);
    Widget field(TextEditingController c, String label, {TextInputType? keyboard, String? Function(String)? check, int? digits}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(controller: c, autovalidateMode: AutovalidateMode.onUserInteraction, keyboardType: keyboard, inputFormatters: digits != null ? [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(digits)] : (keyboard == number ? moneyInput : null), decoration: InputDecoration(labelText: label), validator: (v) => check?.call((v ?? '').trim())),
        );
    String? day(String v) => (int.tryParse(v) ?? 0) >= 1 && int.parse(v) <= 31 ? null : 'Enter 1 to 31';
    String? amount(String v) => v.isEmpty || parseMoney(v) != null ? null : 'Enter a number';
    final first = a != null && group(store, _type).firstOrNull?.id == a.id;
    Future<void> remove() async {
      if (!await confirm(context, 'Delete ${a!.label}?', 'Delete') || !context.mounted) return;
      var gone = false;
      await guard(context, () async => gone = await store.deleteAccount(a.id));
      if (!context.mounted) return;
      gone ? Navigator.popUntil(context, (r) => r.isFirst) : toast(context, 'It has entries or bills, so it cannot be deleted');
    }

    return Sheet(
      title: '${a == null ? 'New' : 'Edit'} ${_card ? 'card' : _type.name}',
      onDelete: a == null || _type == AccountType.cash ? null : remove,
      bottom: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton('Save', onTap: _save)),
      children: [
        if (a != null) ...[
          Tile(
            color: context.skin.a,
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_card ? 'Spent' : 'Balance', style: const TextStyle(fontSize: 12)),
              Amount(balanceNow(a, store.txns), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
              const Text('Changes only through transactions.', style: TextStyle(fontSize: 12)),
            ]),
          ),
          const SizedBox(height: 16),
        ],
        Form(
          key: _form,
          child: Column(children: [
            field(_name, 'Name', check: (v) {
              if (v.isEmpty) return 'Enter a name';
              final name = v.toLowerCase();
              final taken = name != a?.name.toLowerCase() && store.accounts.any((x) => x.id != a?.id && x.name.toLowerCase() == name);
              return taken ? 'Another account has this name' : null;
            }),
            if (a == null) field(_balance, _card ? 'Amount already spent' : 'Opening balance', keyboard: number, check: amount),
            if (_card) ...[
              field(_limit, 'Credit limit', keyboard: number, check: amount),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: field(_statement, 'Bill day', keyboard: TextInputType.number, digits: 2, check: day)),
                const SizedBox(width: 12),
                Expanded(child: field(_due, 'Due day', keyboard: TextInputType.number, digits: 2, check: day)),
              ]),
            ],
            if (_type != AccountType.cash) field(_last4, 'Last 4 digits (optional)', keyboard: TextInputType.number, digits: 4, check: (v) => v.isEmpty || v.length == 4 ? null : 'Enter all 4 digits'),
          ]),
        ),
        if (a != null && !first)
          TextButton(onPressed: () async {
            final all = [for (final x in store.accounts) x.id];
            if (await guard(context, () => store.moveAccount(all.indexOf(a.id), 0)) && context.mounted) Navigator.pop(context);
          }, child: const Text('★ Make default')),
        if (a != null) ...[
          Heading('Transactions', more: '+ Add', onMore: () => addEntry(context, from: a.id)),
          for (final t in store.txns.where((t) => t.accountId == a.id || t.toAccountId == a.id).take(100)) txnItem(context, t, boxed: true, onTap: () => addEntry(context, existing: t)),
          Item(boxed: true, icon: Icons.flag_rounded, tint: context.skin.d, title: 'Opening balance', sub: 'When the account was added', value: money(a.opening)),
        ],
      ],
    );
  }
}
