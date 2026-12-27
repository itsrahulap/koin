import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ledger.dart';
import '../models.dart';
import '../ui.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  var _kind = TxnKind.expense;
  String? _open;

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final list = store.categoriesOf(_kind);
    final category = list.where((c) => c.name == _open).firstOrNull ?? list.firstOrNull;
    final today = dateOnly(DateTime.now());
    final month = category == null ? <Txn>[] : inMonth(store.txns, today).where((t) => t.kind == _kind && t.category == category.name).toList();
    int sum([String? sub]) => month.where((t) => sub == null || t.sub == sub).fold(0, (a, t) => a + t.amount);

    Future<void> addSub(Category c) async {
      final sub = await askName(context, 'New subcategory');
      if (sub == null || !context.mounted) return;
      if (c.subs.any((x) => x.toLowerCase() == sub.toLowerCase())) return toast(context, 'That name is taken');
      await guard(context, () => store.saveCategory(_kind, list.indexOf(c), c.copyWith(subs: [...c.subs, sub])));
    }

    return AnnotatedRegion(
      value: s.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(children: [
                IconButton(tooltip: 'Back', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
                const Expanded(child: Text('Categories', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
                if (list.length > 1)
                IconButton(
                  tooltip: 'Reorder categories',
                  onPressed: () => reorderSheet(context, (store) => [for (final c in store.categoriesOf(_kind)) (c.name, c.name)], (store, from, to) => store.moveCategory(_kind, from, to)),
                  icon: const Icon(Icons.swap_vert_rounded),
                ),
              IconButton(tooltip: 'Add category', onPressed: () => push(context, CategoryForm(_kind)), icon: const Icon(Icons.add_rounded)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Segments(const ['Spend', 'Income'], selected: _kind == TxnKind.expense ? 0 : 1, onPick: (i) => setState(() {
                _kind = i == 0 ? TxnKind.expense : TxnKind.income;
                _open = null;
              })),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(
                  width: 96,
                  child: ListView(padding: const EdgeInsets.fromLTRB(10, 0, 4, 16), children: [
                    for (final c in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Semantics(
                          selected: c.name == category?.name,
                          child: Tile(
                            color: c.name == category?.name ? s.b : s.soft,
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                            onTap: () => setState(() => _open = c.name),
                            child: DefaultTextStyle.merge(
                              style: TextStyle(color: c.name == category?.name ? onTint : s.ink),
                              child: Column(children: [
                                Icon(c.iconFor(''), size: 22, color: c.name == category?.name ? onTint : s.ink),
                                const SizedBox(height: 4),
                                FittedBox(fit: BoxFit.scaleDown, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: c.name.contains(' ') ? 76 : double.infinity), child: Text(c.name, maxLines: c.name.contains(' ') ? 2 : 1, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)))),
                              ]),
                            ),
                          ),
                        ),
                      ),
                  ]),
                ),
                Expanded(
                  child: category == null
                      ? const SizedBox()
                      : ListView(padding: const EdgeInsets.fromLTRB(12, 0, 20, 16), children: [
                          Row(children: [
                            Expanded(child: Text(category.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
                            IconButton(tooltip: 'Edit category', onPressed: () => push(context, CategoryForm(_kind, name: category.name)), icon: const Icon(Icons.edit_rounded)),
                          ]),
                          Text('${money(sum())} this month', style: TextStyle(color: s.mute)),
                          const SizedBox(height: 12),
                          for (final sub in category.subs)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(color: s.soft, borderRadius: BorderRadius.circular(16)),
                                child: Row(children: [
                                  Expanded(child: Text(sub, style: const TextStyle(fontWeight: FontWeight.w600))),
                                  Text(money(sum(sub)), style: const TextStyle(fontWeight: FontWeight.w700)),
                                ]),
                              ),
                            ),
                          const SizedBox(height: 4),
                          BigButton('+ Subcategory', fill: s.b, ink: onTint, onTap: () => addSub(category)),
                        ]),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class CategoryForm extends StatefulWidget {
  const CategoryForm(this.kind, {super.key, this.name});
  final TxnKind kind;
  final String? name;
  @override
  State<CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<CategoryForm> {
  late var _saved = widget.name;
  late final _name = TextEditingController(text: widget.name ?? '');
  int? _icon;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final list = store.categoriesOf(widget.kind);
    final index = list.indexWhere((c) => c.name == _saved);
    final category = index < 0 ? null : list[index];
    final locked = category?.name == 'Other';
    final icon = _icon ?? category?.iconIndex ?? 5;

    Future<void> save() async {
      final name = _name.text.trim();
      if (name.isEmpty || name.contains('/')) return toast(context, name.isEmpty ? 'Enter a name' : 'Enter a name without /');
      if (list.any((c) => c.name.toLowerCase() == name.toLowerCase() && c.name != _saved)) return toast(context, 'That name is taken');
      final next = category?.copyWith(name: name, iconIndex: icon) ?? Category(name, icon, list.length % appColors.length);
      if (!await guard(context, () => store.saveCategory(widget.kind, category == null ? null : index, next)) || !mounted) return;
      setState(() => _saved = name);
      if (context.mounted) toast(context, category == null ? 'Saved. You can add subcategories now.' : 'Saved');
    }

    Future<void> remove() async {
      final lost = widget.kind != TxnKind.expense ? const <String>[] : [for (final b in store.budgets) if (b.categories.isNotEmpty && b.categories.every((e) => e.split('/').first == category!.name)) b.name];
      final also = lost.isEmpty ? '' : ' ${lost.length == 1 ? 'The budget' : 'The budgets'} ${lost.join(', ')} will be deleted too.';
      if (!await confirm(context, 'Delete ${category!.name}? Its entries move to Other.$also', 'Delete') || !context.mounted) return;
      final navigator = Navigator.of(context);
      if (await guard(context, () => store.deleteCategory(widget.kind, index))) navigator.pop();
    }

    Future<void> addSub() async {
      final sub = await askName(context, 'New subcategory');
      if (sub == null || !context.mounted) return;
      if (category!.subs.any((x) => x.toLowerCase() == sub.toLowerCase())) return toast(context, 'That name is taken');
      await guard(context, () => store.saveCategory(widget.kind, index, category.copyWith(subs: [...category.subs, sub])));
    }

    Future<void> rename(String sub) async {
      final to = await askName(context, 'Rename subcategory', sub);
      if (to == null || to == sub || !context.mounted) return;
      if (category!.subs.any((x) => x != sub && x.toLowerCase() == to.toLowerCase())) return toast(context, 'That name is taken');
      await guard(context, () => store.renameSub(widget.kind, index, sub, to));
    }

    Future<void> pickIcon() async {
      final picked = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => IconScreen(icon, name: _name.text)));
      if (picked != null && mounted) setState(() => _icon = picked);
    }

    final s = context.skin;
    return Sheet(title: category == null ? 'New category' : 'Edit category', bottom: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton('Save', onTap: save)), onDelete: category == null || locked ? null : remove, children: [
      Tile(
        color: s.a,
        padding: const EdgeInsets.all(22),
        onTap: pickIcon,
        child: Column(children: [
          Icon(appIcons[icon], size: 56, color: onTint),
          const SizedBox(height: 8),
          Text(_name.text.trim().isEmpty ? 'New category' : _name.text.trim(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ]),
      ),
      Center(child: TextButton(onPressed: pickIcon, child: const Text('Change icon'))),
      TextField(controller: _name, enabled: !locked, onChanged: (_) => setState(() {}), textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Name')),
      if (category != null) ...[
        const Heading('Subcategories'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final sub in category.subs)
            InputChip(
              label: Text(sub),
              onPressed: () => rename(sub),
              deleteButtonTooltipMessage: 'Delete $sub',
              onDeleted: () async {
                if (!await confirm(context, 'Delete $sub? Its entries stay in ${category.name}.', 'Delete') || !context.mounted) return;
                await guard(context, () => store.deleteSub(widget.kind, index, sub));
              },
            ),
          ActionChip(label: const Text('+ Add'), onPressed: addSub),
        ]),
      ],
    ]);
  }
}
