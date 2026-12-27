import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../period.dart';
import '../ui.dart';
import 'accounts.dart';
import 'categories.dart';

Future<void> addEntry(BuildContext context, {Txn? existing, TxnKind kind = TxnKind.expense, String? from, String? to, int? amount, String? category}) =>
    push(context, context.store.accounts.isEmpty ? const AccountForm() : AddScreen(existing: existing, kind: kind, from: from, to: to, amount: amount, category: category));

String typed(String text, String key) {
  if (key == '<') return text.isEmpty ? text : text.substring(0, text.length - 1);
  final next = key == '.' && text.isEmpty ? '0.' : (text == '0' && key != '.' ? key : '$text$key');
  return RegExp(r'^\d{0,9}(\.\d{0,2})?$').hasMatch(next) ? next : text;
}

class AddScreen extends StatefulWidget {
  const AddScreen({super.key, this.existing, this.copy, this.kind = TxnKind.expense, this.from, this.to, this.amount, this.category});
  final Txn? existing, copy;
  final String? category;
  final TxnKind kind;
  final String? from, to;
  final int? amount;
  @override
  State<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends State<AddScreen> {
  late final _old = widget.existing;
  late final _seed = widget.existing ?? widget.copy;
  late var _kind = _seed?.kind ?? widget.kind;
  late var _from = _seed?.accountId ?? widget.from;
  late var _to = _seed?.toAccountId ?? widget.to;
  late var _category = _seed?.category ?? widget.category;
  late var _sub = _seed?.sub ?? '';
  late var _date = _old?.date ?? DateTime.now();
  late var _amount = (_seed?.amount ?? widget.amount) == null ? '' : plain((_seed?.amount ?? widget.amount)!);
  late var _note = _seed?.note ?? '';
  RepeatUnit? _repeat;
  var _saving = false;
  Future<void> _save(String from, String? to) async {
    final amount = parseMoney(_amount) ?? 0;
    if (amount <= 0) return toast(context, 'Enter an amount');
    if (_kind == TxnKind.transfer && (to == null || to == from)) return toast(context, 'Pick two different accounts');
    if (_kind != TxnKind.transfer && !context.store.categoriesOf(_kind).any((c) => c.name == _category)) return toast(context, 'Choose a category');
    if (_saving) return;
    _saving = true;
    final repeat = _old == null ? _repeat : null;
    final transfer = _kind == TxnKind.transfer;
    final txn = Txn(
        id: _old?.id, kind: _kind, amount: amount, date: _date, accountId: from, toAccountId: transfer ? to : null,
        category: transfer ? 'Other' : _category ?? 'Other', sub: transfer ? '' : _sub, note: _note,
        salary: _kind == TxnKind.income && _category == 'Salary');
    final ok = await guard(context, () => repeat == null ? context.store.saveTxn(txn) : context.store.addRepeating(txn, repeat));
    _saving = false;
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final old = _old!, store = context.store;
    final messenger = ScaffoldMessenger.of(context);
    final parts = old.id.split('|');
    final bill = parts.length == 3 && parts.first == 'bill' ? store.bills.where((b) => b.id == parts[1]).firstOrNull : null;
    if (!await guard(context, () => store.deleteTxn(old.id)) || !mounted) return;
    Navigator.pop(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(SnackBar(
      content: const Text('Entry deleted'),
      persist: false,
      action: SnackBarAction(label: 'Undo', onPressed: () async {
        await store.saveTxn(old);
        if (bill != null) await store.saveBill(bill);
      }),
    ));
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: _date.isAfter(now) ? _date : now);
    if (picked != null && mounted) setState(() => _date = DateTime(picked.year, picked.month, picked.day, _date.hour, _date.minute));
  }

  Future<void> _editNote() async {
    final note = await askText(context, 'Note', _note);
    if (note != null && mounted) setState(() => _note = note);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    if (store.accounts.isEmpty) return const Sheet(title: 'New entry', close: true, children: [Text('Add a bank first.')]);
    final expense = _kind == TxnKind.expense, transfer = _kind == TxnKind.transfer;
    final current = store.account(_from);
    final last = lastSource(store);
    final used = transfer ? null : store.account(store.txns.where((t) => t.kind == _kind).firstOrNull?.accountId);
    final from = current ?? used ?? (expense && group(store, last).isNotEmpty ? group(store, last).first : store.accounts.first);
    final others = store.accounts.where((a) => a.id != from.id).toList();
    final to = others.where((a) => a.id == _to).firstOrNull ?? others.firstOrNull;
    final category = store.categoriesOf(_kind).where((c) => c.name == _category).firstOrNull;
    final recent = category != null || transfer ? <String>[] : {for (final t in store.txns.where((t) => t.kind == _kind).take(200)) if (store.categoriesOf(_kind).any((c) => c.name == t.category)) t.category}.take(4).toList();
    final dot = _amount.indexOf('.');
    final whole = grouped(dot < 0 ? _amount : _amount.substring(0, dot));
    final shown = _amount.isEmpty ? '₹0' : '₹$whole${dot < 0 ? '' : _amount.substring(dot)}';
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height, compact = !wide && size.height < 720;
    final keyHeight = wide || compact ? 52.0 : ((size.height - (transfer ? 510 : 480)) / 4).clamp(56.0, 64.0);

    Widget accountRow(String label, Account a, ValueChanged<String> onPick, {String? blocked}) => PickRow(
          slim: compact,
          icon: sourceIcon(a.type),
          tint: s.a,
          label: label,
          value: a.last4.isEmpty ? a.label : '${a.label} •••• ${a.last4}',
          onTap: () async {
            final id = await pickAccount(context, title: label, selected: a.id, blocked: blocked);
            if (id != null && mounted) setState(() => onPick(id));
          },
        );

    Widget quiet(IconData icon, String label, VoidCallback onTap) => TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: s.mute),
          icon: Icon(icon, size: 16),
          label: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 160), child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
          onPressed: onTap,
        );

    Widget key(String value) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Semantics(
              button: true,
              label: value == '<' ? 'Delete digit' : null,
              child: Tile(
                color: s.soft,
                padding: EdgeInsets.zero,
                onTap: () => setState(() => _amount = typed(_amount, value)),
                child: SizedBox(
                  height: keyHeight - 8,
                  child: Center(child: value == '<' ? Icon(Icons.backspace_outlined, color: s.ink) : Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
                ),
              ),
            ),
          ),
        );

    final segments = Segments(const ['Spend', 'Income', 'Transfer'], alignment: Alignment.center, selected: const [TxnKind.expense, TxnKind.income, TxnKind.transfer].indexOf(_kind), onPick: (i) => setState(() {
      final next = const [TxnKind.expense, TxnKind.income, TxnKind.transfer][i];
      if (next == _kind) return;
      _kind = next;
      _category = null;
      _sub = '';
    }));
    final shownAmount = Semantics(liveRegion: true, child: SizedBox(height: compact || wide ? 44 : 56, child: FittedBox(fit: BoxFit.scaleDown, child: Text(shown, style: TextStyle(fontSize: 46, fontWeight: FontWeight.w800, color: _amount.isEmpty ? s.mute : s.ink)))));
    final details = Wrap(alignment: WrapAlignment.center, children: [
      quiet(Icons.calendar_today_rounded, dayText(_date) == dayText(DateTime.now()) ? 'Today' : dayText(_date), _pickDate),
      quiet(Icons.notes_rounded, _note.isEmpty ? 'Add note' : _note, _editNote),
      if (_old == null)
        quiet(Icons.repeat_rounded, switch (_repeat) { RepeatUnit.day => 'Daily', RepeatUnit.week => 'Weekly', RepeatUnit.month => 'Monthly', RepeatUnit.year => 'Yearly', _ => 'No repeat' }, () {
          const units = [null, RepeatUnit.day, RepeatUnit.week, RepeatUnit.month, RepeatUnit.year];
          setState(() => _repeat = units[(units.indexOf(_repeat) + 1) % units.length]);
        }),
    ]);
    final swap = IconButton(
      tooltip: 'Swap accounts',
      style: IconButton.styleFrom(backgroundColor: s.btn, foregroundColor: s.onBtn),
      onPressed: to == null ? null : () => setState(() {
        _from = to.id;
        _to = from.id;
      }),
      icon: Icon(compact ? Icons.swap_horiz_rounded : Icons.swap_vert_rounded),
    );
    final source = accountRow(transfer ? 'From' : (expense ? 'Paid from' : 'Into'), from, (id) => _from = id);
    final target = !transfer
        ? PickRow(
            slim: compact,
            icon: category?.iconFor(_sub) ?? Icons.category_rounded,
            tint: s.b,
            label: 'Category',
            value: category == null ? 'Choose' : (_sub.isEmpty ? category.name : '${category.name} › $_sub'),
            onTap: () async {
              final picked = await pickCategory(context, _kind, _category, _sub);
              if (picked != null && mounted) {
                setState(() {
                  _category = picked.$1;
                  _sub = picked.$2;
                });
              }
            },
          )
        : to != null
            ? accountRow('To', to, (id) => _to = id, blocked: from.id)
            : PickRow(slim: compact, icon: Icons.add_rounded, tint: s.a, label: 'To', value: 'Add another account', onTap: () => push(context, const AccountForm()));
    final pickers = compact
        ? [
            Row(children: [
              Expanded(child: source),
              if (transfer) Padding(padding: const EdgeInsets.only(bottom: 10), child: swap) else const SizedBox(width: 10),
              Expanded(child: target),
            ]),
          ]
        : [
            source,
            if (transfer) ...[Center(child: swap), const SizedBox(height: 6)],
            target,
            if (recent.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Chips(recent, selected: const {}, onPick: (i) => setState(() {
                  _category = recent[i];
                  _sub = '';
                })),
              ),
          ];
    final keypad = Column(children: [
      for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9'], ['.', '0', '<']]) Row(children: [for (final v in row) key(v)]),
    ]);
    final save = BigButton('Save', onTap: () => _save(from.id, to?.id));
    final fields = [
      segments,
      Padding(padding: EdgeInsets.only(top: compact || wide ? 0 : 8), child: shownAmount),
      details,
      const SizedBox(height: 6),
      ...pickers,
    ];

    final sheet = Sheet(
      close: true,
      title: _old != null ? 'Edit entry' : (expense ? 'New spend' : 'New entry'),
      onDelete: _old == null ? null : _delete,
      action: 'Duplicate',
      actionIcon: _old == null ? null : Icons.copy_rounded,
      onAction: _old == null ? null : () => Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => AddScreen(copy: _old))),
      bottom: wide ? null : Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: compact ? Column(mainAxisSize: MainAxisSize.min, children: [keypad, const SizedBox(height: 6), save]) : save),
      children: wide
          ? [
              Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 16, children: [
                Expanded(child: Column(children: fields)),
                Expanded(child: Column(children: [keypad, const SizedBox(height: 6), save])),
              ]),
            ]
          : [...fields, if (!compact) keypad],
    );
    return sheet;
  }
}

Future<T?> _bottomSheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.skin.sheet,
      builder: (c) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(c).height * 0.7,
          child: ScaffoldMessenger(
            child: Scaffold(backgroundColor: Colors.transparent, resizeToAvoidBottomInset: false, body: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: child)),
          ),
        ),
      ),
    );

Future<String?> pickAccount(BuildContext context, {required String title, required String selected, String? blocked}) {
  var type = context.store.account(selected)?.type ?? AccountType.bank;
  return _bottomSheet<String>(
    context,
    StatefulBuilder(builder: (context, setSheet) {
      final s = context.skin, store = context.store;
      return _Split(
        title: title,
        rail: [
          for (final t in sources) (sourceIcon(t), t == AccountType.card ? 'Card' : sourceName(t), t == type, () => setSheet(() => type = t)),
        ],
        children: [
          for (final a in group(store, type))
            _Choice(
              title: a.label,
              sub: a.id == blocked ? 'Moving from' : money(balanceNow(a, store.txns)),
              selected: a.id == selected,
              onTap: a.id == blocked ? null : () => Navigator.pop(context, a.id),
            ),
          if (type != AccountType.cash || group(store, type).isEmpty)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: s.ink),
              icon: const Icon(Icons.add_rounded),
              label: Text('Add ${type == AccountType.card ? 'card' : type.name}'),
              onPressed: () => push(context, AccountForm(type: type)),
            ),
        ],
      );
    }),
  );
}

Future<(String, String)?> pickCategory(BuildContext context, TxnKind kind, String? selected, String sub) {
  var open = selected ?? (context.store.categoriesOf(kind).firstOrNull?.name ?? 'Other');
  var chosen = sub;
  return _bottomSheet<(String, String)>(
    context,
    StatefulBuilder(builder: (context, setSheet) {
      final s = context.skin, store = context.store;
      final list = store.categoriesOf(kind);
      Widget add(String label, VoidCallback onTap) => TextButton.icon(style: TextButton.styleFrom(foregroundColor: s.ink), icon: const Icon(Icons.add_rounded), label: Text(label), onPressed: onTap);
      if (list.isEmpty) return _Split(title: 'Category', children: [add('Add category', () => push(context, CategoryForm(kind)))]);
      final index = list.indexWhere((c) => c.name == open);
      final category = list[index < 0 ? 0 : index];
      return _Split(
        title: 'Category',
        rail: [
          for (final c in list) (c.iconFor(''), c.name, c.name == category.name, () => setSheet(() {
            if (c.name != category.name) chosen = '';
            open = c.name;
          })),
        ],
        done: () => Navigator.pop(context, (category.name, chosen)),
        children: [
          _Choice(title: '${category.name} only', selected: chosen.isEmpty, onTap: () => setSheet(() => chosen = '')),
          for (final x in category.subs) _Choice(title: x, selected: chosen == x, onTap: () => setSheet(() => chosen = x)),
          add('Add subcategory', () async {
            final name = await askName(context, 'New subcategory');
            if (name == null || !context.mounted) return;
            if (category.subs.any((x) => x.toLowerCase() == name.toLowerCase())) return toast(context, 'That name is taken');
            if (await guard(context, () => store.saveCategory(kind, list.indexOf(category), category.copyWith(subs: [...category.subs, name])))) setSheet(() => chosen = name);
          }),
          add('Add category', () async {
            final before = list.length;
            await push(context, CategoryForm(kind));
            if (context.mounted && store.categoriesOf(kind).length > before) {
              setSheet(() {
                open = store.categoriesOf(kind).last.name;
                chosen = '';
              });
            }
          }),
        ],
      );
    }),
  );
}

class _Split extends StatelessWidget {
  const _Split({required this.title, required this.children, this.rail = const [], this.done});
  final String title;
  final List<(IconData, String, bool, VoidCallback)> rail;
  final List<Widget> children;
  final VoidCallback? done;
  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      Expanded(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (rail.isNotEmpty) ...[
            Container(
              width: 92,
              decoration: BoxDecoration(color: s.soft, borderRadius: BorderRadius.circular(18)),
              child: ListView(padding: const EdgeInsets.all(6), children: [
                for (final (icon, label, on, tap) in rail)
                  Semantics(
                    button: true,
                    selected: on,
                    child: InkWell(
                      onTap: tap,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                        decoration: BoxDecoration(color: on ? s.sheet : Colors.transparent, borderRadius: BorderRadius.circular(14)),
                        child: Column(children: [
                          Icon(icon, size: 22, color: on ? s.ink : s.mute),
                          const SizedBox(height: 4),
                          FittedBox(fit: BoxFit.scaleDown, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: label.contains(' ') ? 72 : double.infinity), child: Text(label, maxLines: label.contains(' ') ? 2 : 1, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: on ? FontWeight.w700 : null)))),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(child: ListView(padding: EdgeInsets.zero, children: children)),
        ]),
      ),
      if (done != null) ...[const SizedBox(height: 10), BigButton('Done', onTap: done)],
    ]);
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.title, this.sub, required this.selected, required this.onTap});
  final String title;
  final String? sub;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        selected: selected,
        child: Tile(
          color: selected ? s.b : s.soft,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: onTap,
          child: Row(children: [
            Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: onTap == null ? s.mute : null))),
            if (sub != null) Text(sub!, style: TextStyle(fontSize: 12, color: selected ? onTint : s.mute)),
            if (selected) const Padding(padding: EdgeInsets.only(left: 8), child: Icon(Icons.check_rounded, size: 18, color: onTint)),
          ]),
        ),
      ),
    );
  }
}
