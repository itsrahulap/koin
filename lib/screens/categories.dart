import 'package:flutter/material.dart';

import '../models.dart';
import '../ui.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  var _kind = TxnKind.expense;

  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    final list = context.store.categoriesOf(_kind);
    return Sheet(
      title: 'Categories',
      bottom: Padding(padding: const EdgeInsets.fromLTRB(48, 6, 48, 10), child: BigButton('Add category', onTap: () => push(context, CategoryForm(_kind)))),
      children: [
        Segments(const ['Spend', 'Income'], selected: _kind == TxnKind.expense ? 0 : 1, onPick: (i) => setState(() => _kind = i == 0 ? TxnKind.expense : TxnKind.income)),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, box) => Wrap(spacing: 12, runSpacing: 12, children: [
            for (final (i, c) in list.indexed)
              Tile(
                color: s.tints[i % 4],
                width: (box.maxWidth - 12) / 2,
                onTap: () => push(context, CategoryForm(_kind, name: c.name)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  IconBox(c.iconFor(''), color: Colors.white),
                  const SizedBox(height: 40),
                  Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  Text(c.subs.isEmpty ? 'No subcategories' : c.subs.join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                ]),
              ),
          ]),
        ),
      ],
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

  Future<String?> _ask(String title, [String initial = '']) async {
    var value = initial;
    final result = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: TextFormField(initialValue: initial, autofocus: true, textCapitalization: TextCapitalization.sentences, onChanged: (v) => value = v),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, value.trim()), child: const Text('Save')),
        ],
      ),
    );
    return result == null || result.isEmpty || result.contains('/') ? null : result;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final list = store.categoriesOf(widget.kind);
    final index = list.indexWhere((c) => c.name == _saved);
    final category = index < 0 ? null : list[index];
    final locked = category?.name == 'Other';
    final icon = _icon ?? category?.iconIndex ?? 5;

    Future<void> save() async {
      final name = _name.text.trim();
      if (name.isEmpty || name.contains('/')) return toast(context, 'Enter a name without /');
      if (list.any((c) => c.name.toLowerCase() == name.toLowerCase() && c.name != _saved)) return toast(context, 'That name is taken');
      final next = category?.copyWith(name: name, iconIndex: icon) ?? Category(name, icon, list.length % appColors.length);
      if (await guard(context, () => store.saveCategory(widget.kind, category == null ? null : index, next)) && mounted) setState(() => _saved = name);
      if (category == null && context.mounted) toast(context, 'Saved. You can add subcategories now.');
    }

    return Sheet(title: category == null ? 'New category' : category.name, children: [
      TextField(controller: _name, enabled: !locked, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Name')),
      const Heading('Icon'),
      SizedBox(
        height: 160,
        child: GridView.extent(maxCrossAxisExtent: 48, children: [
          for (final (_, icons) in iconGroups)
            for (final data in icons)
              IconButton(
                tooltip: 'Icon ${appIcons.indexOf(data) + 1}',
                isSelected: appIcons.indexOf(data) == icon,
                style: IconButton.styleFrom(backgroundColor: appIcons.indexOf(data) == icon ? s.a : null, foregroundColor: appIcons.indexOf(data) == icon ? onTint : s.ink),
                onPressed: () => setState(() => _icon = appIcons.indexOf(data)),
                icon: Icon(data),
              ),
        ]),
      ),
      const SizedBox(height: 12),
      BigButton('Save', onTap: save),
      if (category != null) ...[
        const Heading('Subcategories'),
        for (final sub in category.subs)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(sub),
            onTap: () async {
              final to = await _ask('Rename subcategory', sub);
              if (to == null || to == sub || category.subs.contains(to) || !context.mounted) return;
              await guard(context, () => store.renameSub(widget.kind, index, sub, to));
            },
            trailing: IconButton(
              tooltip: 'Delete $sub',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                if (!await confirm(context, 'Delete $sub? Its entries stay in ${category.name}.', 'Delete') || !context.mounted) return;
                await guard(context, () => store.deleteSub(widget.kind, index, sub));
              },
            ),
          ),
        TextButton.icon(
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add subcategory'),
          onPressed: () async {
            final sub = await _ask('New subcategory');
            if (sub == null || category.subs.contains(sub) || !context.mounted) return;
            await guard(context, () => store.saveCategory(widget.kind, index, category.copyWith(subs: [...category.subs, sub])));
          },
        ),
        if (!locked)
          TextButton(
            onPressed: () async {
              if (!await confirm(context, 'Delete ${category.name}? Its entries move to Other.', 'Delete') || !context.mounted) return;
              final navigator = Navigator.of(context);
              if (await guard(context, () => store.deleteCategory(widget.kind, index))) navigator.pop();
            },
            child: Text('Delete category', style: TextStyle(color: s.bad)),
          ),
      ],
    ]);
  }
}
