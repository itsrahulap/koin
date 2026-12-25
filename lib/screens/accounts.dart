import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ledger.dart';
import '../models.dart';
import '../period.dart';
import '../store.dart';
import '../ui.dart';
import 'activity.dart';
import 'add.dart';
import 'card.dart';
import 'home.dart';

List<int> balanceTrend(Store store, Account a) {
  final today = dateOnly(DateTime.now());
  return [for (final (_, v) in balanceSeries([a], store.txns, addDays(today, -29), today)) v];
}

class BanksScreen extends StatefulWidget {
  const BanksScreen({super.key, this.setup = false});
  final bool setup;
  @override
  State<BanksScreen> createState() => _BanksScreenState();
}

class _BanksScreenState extends State<BanksScreen> {
  var _type = AccountType.bank;
  String? _front;

  Future<void> _reorder() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        backgroundColor: context.skin.sheet,
        builder: (_) => SafeArea(
          child: Builder(builder: (c) {
            final store = c.store, list = group(store, _type);
            return ReorderableListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              onReorderItem: (from, to) {
                final all = [for (final a in store.accounts) a.id];
                guard(c, () => store.moveAccount(all.indexOf(list[from].id), all.indexOf(list[to].id)));
              },
              children: [
                for (final a in list) ListTile(key: ValueKey(a.id), title: Text(a.label), trailing: const Icon(Icons.drag_handle_rounded)),
              ],
            );
          }),
        ),
      );

  Widget _row(Account a, int i, bool first) {
    final s = context.skin, store = context.store;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Tile(
        color: s.soft,
        onTap: () => push(context, AccountScreen(a.id)),
        child: Column(children: [
          Row(children: [
            IconBox(sourceIcon(a.type), color: s.tints[i % 4]),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(first ? '${a.label} ★' : a.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                if (a.last4.isNotEmpty) Text('•• ${a.last4}', style: TextStyle(fontSize: 12, color: s.mute)),
              ]),
            ),
            Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(money(balanceNow(a, store.txns)), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)))),
          ]),
          const SizedBox(height: 10),
          Spark(balanceTrend(store, a), color: s.good, height: 30),
        ]),
      ),
    );
  }

  Widget _wallet(List<Account> cards) {
    final s = context.skin, store = context.store;
    final front = cards.where((a) => a.id == _front).firstOrNull ?? cards.first;
    final back = cards.where((a) => a.id != front.id).toList();
    final status = cardStatus(front, store.txns, DateTime.now());
    final strip = tall(context, 52), face = tall(context, 176);
    return SizedBox(
      height: back.length * strip + face,
      child: Stack(children: [
        for (final (i, a) in back.indexed)
          Positioned(
            top: i * strip,
            left: 0,
            right: 0,
            height: strip + 30,
            child: Tile(
              color: s.tints[(cards.indexOf(a) + 1) % 4],
              onTap: () => setState(() => _front = a.id),
              child: Align(
                alignment: Alignment.topCenter,
                child: Row(children: [
                  Expanded(child: Text(a.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                  Text(money(balanceNow(a, store.txns)), style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ),
        Positioned(
          top: back.length * strip,
          left: 0,
          right: 0,
          height: face,
          child: Press((onPress) => Material(
                color: s.hero,
                elevation: 6,
                borderRadius: BorderRadius.circular(22),
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => push(context, CardScreen(front.id)),
                  onHighlightChanged: onPress,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: DefaultTextStyle.merge(
                      style: TextStyle(color: s.onHero),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(front.id == cards.first.id ? '${front.label} ★' : front.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Amount(balanceNow(front, store.txns), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800)))),
                        if (front.last4.isNotEmpty) Text('•••• ${front.last4}', style: TextStyle(color: s.heroMute)),
                        Text(status.billed > 0 ? '${money(status.billed)} due ${shortDate(status.dueDate)}' : 'Nothing due', style: TextStyle(fontSize: 12, color: s.heroMute)),
                      ]),
                    ),
                  ),
                ),
              )),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final list = group(store, _type);
    final card = _type == AccountType.card, cash = _type == AccountType.cash;
    void add() => push(context, AccountForm(type: _type));
    final (label, action) = cash && list.isNotEmpty
        ? ('Add cash spend', () { addEntry(context, from: list.first.id); })
        : (card ? 'Add a card' : (cash ? 'Add cash' : 'Add a bank'), add);
    final recent = cash ? store.txns.where((t) => list.any((a) => a.id == t.accountId || a.id == t.toAccountId)).take(10).toList() : <Txn>[];

    Widget tab(AccountType type, String name) => Expanded(
          child: Semantics(
            selected: type == _type,
            child: Tile(
              color: type == _type ? tabAccent(context) : Color.alphaBlend(s.onHero.withValues(alpha: 0.12), s.hero),
              padding: const EdgeInsets.all(12),
              onTap: () => setState(() => _type = type),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: type == _type ? onTint : s.onHero),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(type == _type ? '✓ $name' : name, style: const TextStyle(fontSize: 12)),
                  SizedBox(height: tall(context, 24), child: FittedBox(fit: BoxFit.scaleDown, child: Text(money(groupTotal(store, type)), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)))),
                ]),
              ),
            ),
          ),
        );

    return HeroPage(
      bottom: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: widget.setup ? Column(mainAxisSize: MainAxisSize.min, children: [BigButton(label, onTap: action), TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done'))]) : BigButton(label, onTap: action))),
      header: [
        Row(children: [
          if (ModalRoute.of(context)?.canPop ?? false) IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
          const Expanded(child: Text('Accounts', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
          if (!cash || list.isEmpty) IconButton(tooltip: 'Add account', onPressed: add, icon: const Icon(Icons.add_rounded)),
        ]),
        const SizedBox(height: 14),
        Row(spacing: 8, children: [tab(AccountType.bank, 'Banks'), tab(AccountType.cash, 'Cash'), tab(AccountType.card, 'Cards')]),
      ],
      children: [
        Heading(card ? 'Credit cards' : (cash ? 'Cash' : 'Banks'), more: list.length > 1 ? 'Reorder' : null, onMore: _reorder),
        if (list.isEmpty) Text(card ? 'No cards yet.' : (cash ? 'No cash yet.' : 'No banks yet.'), style: TextStyle(color: s.mute)),
        if (card && list.isNotEmpty) _wallet(list),
        if (!card) for (final (i, a) in list.indexed) _row(a, cash ? 1 : i, i == 0),
        if (recent.isNotEmpty) ...[
          const Heading('Recent'),
          for (final t in recent) txnItem(context, t, onTap: () => addEntry(context, existing: t)),
        ],
      ],
    );
  }
}

class AccountScreen extends StatefulWidget {
  const AccountScreen(this.id, {super.key});
  final String id;
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  var _flow = 0;
  var _limit = 200;

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final a = store.account(widget.id);
    if (a == null) return const Sheet(title: 'Account', children: [Text('This account was deleted.')]);
    bool into(Txn t) => (t.kind == TxnKind.income && t.accountId == a.id) || (t.kind == TxnKind.transfer && t.toAccountId == a.id);
    final all = store.txns.where((t) => t.accountId == a.id || t.toAccountId == a.id).toList();
    final month = inMonth(all, dateOnly(DateTime.now()));
    final shown = _flow == 0 ? all : all.where((t) => into(t) == (_flow == 1)).toList();
    int sum(bool inward) => month.where((t) => into(t) == inward).fold(0, (x, t) => x + t.amount);
    return HeroPage(
      bottom: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton('Add entry', onTap: () => addEntry(context, from: a.id)))),
      header: [
        Row(children: [
          IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
          Expanded(child: Text(a.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          IconButton(tooltip: 'Edit account', onPressed: () => push(context, AccountForm(account: a)), icon: const Icon(Icons.edit_rounded)),
        ]),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, spacing: 10, children: [
            Amount(balanceNow(a, store.txns), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800)),
            if (a.last4.isNotEmpty) Text('•••• ${a.last4}', style: TextStyle(color: s.heroMute)),
          ]),
        ),
        Text('+ ${money(sum(true))} in · - ${money(sum(false))} out this month', style: TextStyle(fontSize: 12, color: s.heroMute)),
        const SizedBox(height: 14),
        Spark(balanceTrend(store, a), color: s.onHero == Colors.white ? s.b : s.ink, height: 60),
      ],
      children: [
        Chips(const ['All', 'In', 'Out'], selected: {_flow}, onPick: (i) => setState(() => _flow = i)),
        const SizedBox(height: 12),
        for (final t in shown.take(_limit)) txnItem(context, t, boxed: true, onTap: () => addEntry(context, existing: t)),
        if (shown.length > _limit) TextButton(onPressed: () => setState(() => _limit += 200), child: const Text('Show more')),
        if (_flow != 2) Item(boxed: true, icon: Icons.flag_rounded, tint: s.d, title: 'Opening balance', sub: 'When the account was added', value: money(a.opening)),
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
  final _name = TextEditingController(), _balance = TextEditingController(), _limit = TextEditingController(), _statement = TextEditingController(), _due = TextEditingController(), _last4 = TextEditingController();
  var _loaded = false;
  var _shown = '';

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
    final now = balanceNow(a, context.store.txns);
    _shown = _balance.text = plain(isCard(a) ? -now : now);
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
        id: a?.id, name: _name.text.trim(), type: a?.type ?? widget.type,
        opening: a == null ? (_card ? -entered.abs() : entered) : (_balance.text == _shown || _balance.text.trim().isEmpty ? a.opening : a.opening + (_card ? -entered : entered) - balanceNow(a, context.store.txns)),
        limit: limit, statementDay: _card ? int.parse(_statement.text) : 1, dueDay: _card ? int.parse(_due.text) : 1,
        last4: _last4.text.trim(), shortName: a?.shortName ?? '', icon: a?.icon, color: a?.color, paidStatement: a?.paidStatement, dueAmount: a?.dueAmount, dueFor: a?.dueFor);
    if (a == null && _card) {
      final status = cardStatus(next, const [], DateTime.now());
      if (status.dueDate.isBefore(dateOnly(DateTime.now()))) next = next.billed(0, status.statementDate);
    }
    if (await guard(context, () => context.store.saveAccount(next)) && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.account, store = context.store;
    const number = TextInputType.numberWithOptions(decimal: true, signed: true);
    Widget field(TextEditingController c, String label, {TextInputType? keyboard, String? Function(String)? check, int? digits}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(controller: c, autovalidateMode: AutovalidateMode.onUserInteraction, keyboardType: keyboard, inputFormatters: digits != null ? [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(digits)] : (keyboard == number ? moneyInput : null), decoration: InputDecoration(labelText: label), onChanged: c == _limit ? (_) => setState(() {}) : null, validator: (v) => check?.call((v ?? '').trim())),
        );
    String? day(String v) => (int.tryParse(v) ?? 0) >= 1 && int.parse(v) <= 31 ? null : 'Enter 1 to 31';
    String? amount(String v) => v.isEmpty || parseMoney(v) != null ? null : 'Enter a number';
    final first = a != null && group(store, _type).firstOrNull?.id == a.id;
    Future<void> remove() async {
      if (!await confirm(context, 'Delete ${a!.label}?', 'Delete') || !context.mounted) return;
      var gone = false;
      await guard(context, () async => gone = await store.deleteAccount(a.id));
      if (!context.mounted) return;
      gone ? Navigator.popUntil(context, (r) => r.isFirst) : toast(context, 'It is used by entries, bills or budgets, so it cannot be deleted');
    }

    return Sheet(
      title: '${a == null ? 'New' : 'Edit'} ${_card ? 'card' : _type.name}',
      onDelete: a == null || _type == AccountType.cash ? null : remove,
      bottom: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton('Save', onTap: _save)),
      children: [
        if (a != null && _card && (parseMoney(_limit.text) ?? 0) > 0) ...[
          () {
            final limit = parseMoney(_limit.text)!, used = cardStatus(a, store.txns, DateTime.now()).outstanding;
            return Donut(
              [((limit - used).clamp(0, limit), context.skin.good), (used.clamp(0, limit), context.skin.line)],
              size: 190,
              stroke: 18,
              center: SizedBox(
                width: 130,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  FittedBox(child: Text(money(limit - used), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
                  Text('available', style: TextStyle(fontSize: 12, color: context.skin.mute)),
                ]),
              ),
            );
          }(),
          const SizedBox(height: 16),
        ],
        Form(
          key: _form,
          child: Column(children: [
            if (_card) field(_limit, 'Credit limit', keyboard: number, check: amount),
            field(_name, 'Name', check: (v) {
              if (v.isEmpty) return 'Enter a name';
              final name = v.toLowerCase();
              final taken = name != a?.name.toLowerCase() && store.accounts.any((x) => x.id != a?.id && x.name.toLowerCase() == name);
              return taken ? 'Another account has this name' : null;
            }),
            field(_balance, a == null ? (_card ? 'Amount already spent' : 'Opening balance') : (_card ? 'Amount owed now' : 'Balance now'), keyboard: number, check: amount),
            if (a != null) const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('Change this only to correct a mistake. It is not counted as a spend.', style: TextStyle(fontSize: 12))),
            if (_card) ...[
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: field(_statement, 'Statement day (1-31)', keyboard: TextInputType.number, digits: 2, check: day)),
                const SizedBox(width: 12),
                Expanded(child: field(_due, 'Due day (1-31)', keyboard: TextInputType.number, digits: 2, check: day)),
              ]),
            ],
            if (_type != AccountType.cash) field(_last4, 'Last 4 digits (optional)', keyboard: TextInputType.number, digits: 4, check: (v) => v.isEmpty || v.length == 4 ? null : 'Enter all 4 digits'),
          ]),
        ),
        if (a != null && !first)
          TextButton(onPressed: () async {
            final all = [for (final x in store.accounts) x.id];
            await guard(context, () => store.moveAccount(all.indexOf(a.id), 0));
          }, child: const Text('★ Make default')),
        if (a != null && _card) ...[
          TextButton(
            onPressed: () => push(context, ActivityScreen(account: a.id)),
            child: Text(() {
              final n = store.txns.where((t) => t.accountId == a.id || t.toAccountId == a.id).length;
              return 'See $n ${n == 1 ? 'transaction' : 'transactions'}  ›';
            }()),
          ),
        ],
      ],
    );
  }
}
