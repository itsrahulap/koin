import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../period.dart';
import '../ui.dart';
import 'accounts.dart';

Future<void> addEntry(BuildContext context, {Txn? existing, TxnKind kind = TxnKind.expense, String? from, String? to, int? amount}) =>
    push(context, context.store.accounts.isEmpty ? const AccountForm() : AddScreen(existing: existing, kind: kind, from: from, to: to, amount: amount));

class AddScreen extends StatefulWidget {
  const AddScreen({super.key, this.existing, this.kind = TxnKind.expense, this.from, this.to, this.amount});
  final Txn? existing;
  final TxnKind kind;
  final String? from, to;
  final int? amount;
  @override
  State<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends State<AddScreen> {
  late final _old = widget.existing;
  late var _kind = _old?.kind ?? widget.kind;
  late var _from = _old?.accountId ?? widget.from;
  late var _to = _old?.toAccountId ?? widget.to;
  late var _category = _old?.category;
  late var _sub = _old?.sub ?? '';
  late var _date = _old?.date ?? DateTime.now();
  late final _amount = TextEditingController(text: (_old?.amount ?? widget.amount) == null ? '' : plain((_old?.amount ?? widget.amount)!));
  late final _note = TextEditingController(text: _old?.note ?? '');
  var _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(String from, String? to) async {
    final amount = parseMoney(_amount.text) ?? 0;
    if (amount <= 0) return toast(context, 'Enter an amount');
    if (_kind == TxnKind.transfer && (to == null || to == from)) return toast(context, 'Pick two different accounts');
    if (_saving) return;
    _saving = true;
    final warning = _warning(from, amount);
    if (warning != null && !(await confirm(context, warning, 'Save') && mounted)) {
      _saving = false;
      return;
    }
    final transfer = _kind == TxnKind.transfer;
    final txn = Txn(
        id: _old?.id, kind: _kind, amount: amount, date: _date, accountId: from, toAccountId: transfer ? to : null,
        category: transfer ? 'Other' : _category ?? 'Other', sub: transfer ? '' : _sub, note: _note.text.trim(),
        salary: _kind == TxnKind.income && _category == 'Salary');
    final ok = await guard(context, () => context.store.saveTxn(txn));
    _saving = false;
    if (ok && mounted) Navigator.pop(context);
  }

  String? _warning(String from, int amount) {
    final old = _old;
    if (_kind == TxnKind.income || (old != null && old.accountId == from && amount <= old.amount)) return null;
    final store = context.store;
    final a = store.account(from)!;
    final before = balanceNow(a, store.txns.where((t) => t.id != old?.id)), after = before - amount;
    if (isCard(a)) return a.limit > 0 && -after > a.limit ? '${a.label} will be ${money(-after - a.limit)} over its limit. Save anyway?' : null;
    return before >= 0 && after < 0 ? '${a.label} will drop to ${money(after)}. Save anyway?' : null;
  }

  Future<void> _delete() async {
    if (!await confirm(context, 'Delete this entry?', 'Delete') || !mounted) return;
    if (await guard(context, () => context.store.deleteTxn(_old!.id)) && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    if (store.accounts.isEmpty) return const Sheet(title: 'New entry', close: true, children: [Text('Add a bank first.')]);
    final expense = _kind == TxnKind.expense;
    final current = store.account(_from);
    final last = lastSource(store);
    final source = current?.type ?? (group(store, last).isNotEmpty ? last : store.accounts.first.type);
    final options = expense ? group(store, source) : store.accounts;
    final from = current?.id ?? options.first.id;
    final others = store.accounts.where((a) => a.id != from).toList();
    final to = others.any((a) => a.id == _to) ? _to : others.firstOrNull?.id;
    final categories = store.categoriesOf(_kind);
    final category = categories.where((c) => c.name == _category).firstOrNull;

    Widget accounts(List<Account> list, String? selected, ValueChanged<String> onPick) =>
        Chips([for (final a in list) a.label], selected: {list.indexWhere((a) => a.id == selected)}, tint: s.a, onPick: (i) => setState(() => onPick(list[i].id)));

    Widget choice(AccountType value, String sub) {
      final on = source == value;
      final list = group(store, value);
      return ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        selected: on,
        leading: Icon(on ? Icons.check_circle_rounded : Icons.circle_outlined, color: on ? s.ink : s.line, size: 28),
        title: Text(sourceName(value), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: s.ink)),
        subtitle: Text(list.isEmpty ? 'Tap to add' : sub, style: TextStyle(fontSize: 12, color: s.mute)),
        onTap: () => list.isEmpty ? push(context, AccountForm(type: value)) : setState(() => _from = list.first.id),
      );
    }

    return Sheet(
      close: true,
      title: _old == null ? 'New entry' : 'Edit entry',
      onDelete: _old == null ? null : _delete,
      bottom: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton('Save', onTap: () => _save(from, to))),
      children: [
        Segments(const ['Spend', 'Income', 'Transfer'], selected: const [TxnKind.expense, TxnKind.income, TxnKind.transfer].indexOf(_kind), onPick: (i) => setState(() {
          final next = const [TxnKind.expense, TxnKind.income, TxnKind.transfer][i];
          if (next == _kind) return;
          _kind = next;
          _category = null;
          _sub = '';
        })),
        SizedBox(
          height: shortScreen(context) ? 120 : 210,
          child: CustomPaint(
            painter: _Dial(s.a, s.ink),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 60),
                child: TextField(
                  controller: _amount,
                  autofocus: _old == null && widget.amount == null,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: moneyInput,
                  onChanged: (_) => setState(() {}),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: _amount.text.length > 7 ? 26 : 36, fontWeight: FontWeight.w700),
                  decoration: const InputDecoration(hintText: '₹0', filled: false, border: InputBorder.none),
                ),
              ),
            ),
          ),
        ),
        Center(
          child: TextButton.icon(
            icon: const Icon(Icons.calendar_today_rounded, size: 18),
            label: Text(dayText(_date)),
            onPressed: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: _date.isAfter(now) ? _date : now);
              if (picked != null) setState(() => _date = DateTime(picked.year, picked.month, picked.day, _date.hour, _date.minute));
            },
          ),
        ),
        if (expense) ...[
          choice(AccountType.bank, 'Paid straight from your bank'),
          choice(AccountType.cash, 'Paid in notes and coins'),
          choice(AccountType.card, 'Added to the next bill'),
          const SizedBox(height: 6),
          accounts(options, from, (id) => _from = id),
        ] else ...[
          Heading(_kind == TxnKind.income ? 'Into' : 'From'),
          accounts(options, from, (id) => _from = id),
          if (_kind == TxnKind.transfer) ...[
            const Heading('To'),
            accounts(others, to, (id) => _to = id),
          ],
        ],
        if (_kind != TxnKind.transfer) ...[
          const Heading('Category'),
          Chips([for (final c in categories) c.name], selected: {categories.indexWhere((c) => c.name == _category)}, onPick: (i) => setState(() {
            _category = categories[i].name;
            _sub = '';
          })),
          if (category != null && category.subs.isNotEmpty) ...[
            const Heading('Subcategory'),
            Chips(category.subs, selected: {category.subs.indexOf(_sub)}, tint: s.a, onPick: (i) => setState(() => _sub = _sub == category.subs[i] ? '' : category.subs[i])),
          ],
        ],
        const SizedBox(height: 16),
        TextField(controller: _note, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Note (optional)')),
      ],
    );
  }
}

class _Dial extends CustomPainter {
  _Dial(this.track, this.ink);
  final Color track, ink;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: size.center(const Offset(0, 8)), radius: math.min(size.height / 2 - 10, size.width / 2 - 20));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 10;
    canvas.drawArc(rect, math.pi * 0.75, math.pi * 1.5, false, paint..color = track);
    canvas.drawArc(rect, math.pi * 0.75, math.pi * 0.4, false, paint
      ..color = ink
      ..strokeWidth = 5);
  }

  @override
  bool shouldRepaint(_Dial old) => old.track != track || old.ink != ink;
}
