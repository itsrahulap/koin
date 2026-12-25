import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../import_csv.dart';
import '../import_kosh.dart';
import '../ui.dart';
import 'accounts.dart';
import 'bills.dart';
import 'categories.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _import(BuildContext context) async {
    final store = context.store;
    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      final file = await openFile();
      if (file == null) return;
      final text = await file.readAsString();
      final int added;
      if (text.trimLeft().startsWith('{')) {
        added = text.contains('wallet-backup') ? await store.importKosh(readKosh(text)) : await store.importBackup(text);
      } else {
        final data = readTrackWallet(text, store.accounts);
        added = await store.importAll(data.accounts, data.txns);
      }
      message = 'Imported $added entries';
    } on FormatException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Could not import that file';
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _export(BuildContext context) async {
    final store = context.store;
    final messenger = ScaffoldMessenger.of(context);
    String? message;
    try {
      final day = DateTime.now().toIso8601String().substring(0, 10);
      final saved = await const MethodChannel('koin/files').invokeMethod<bool>('save', {'name': 'koin-$day.json', 'content': store.exportBackup()});
      if (saved == true) message = 'Backup saved';
    } catch (_) {
      message = 'Could not save the backup';
    }
    if (message != null) messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    return Sheet(title: 'Settings', children: [
      const Center(child: Logo(size: 72)),
      const SizedBox(height: 16),
      for (final (i, (icon, label, tap)) in [
        (Icons.palette_rounded, 'Theme', () => push(context, const ThemeScreen())),
        (Icons.account_balance_rounded, 'Accounts', () => push(context, const BanksScreen())),
        (Icons.category_rounded, 'Categories', () => push(context, const CategoriesScreen())),
        (Icons.receipt_long_rounded, 'Bills', () => push(context, const BillsScreen())),
        (Icons.upload_file_rounded, 'Import data', () => _import(context)),
        if (Theme.of(context).platform != TargetPlatform.iOS) (Icons.download_rounded, 'Export backup', () => _export(context)),
      ].indexed)
        Item(boxed: true, icon: icon, tint: s.tints[i % 4], title: label, onTap: tap),
    ]);
  }
}

class ThemeScreen extends StatelessWidget {
  const ThemeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    return Sheet(title: 'Theme', children: [
      Text('Changes colours, the logo and the home screen icon.', style: TextStyle(color: s.mute)),
      const SizedBox(height: 12),
      for (final e in skins.entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            selected: e.key == store.skin,
            tileColor: s.soft,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: e.key == store.skin ? BorderSide(color: s.ink, width: 2) : BorderSide.none),
            leading: Row(mainAxisSize: MainAxisSize.min, children: [
              Logo(size: 40, skin: e.key),
            ]),
            title: Text(e.value.label, style: TextStyle(color: s.ink)),
            trailing: e.key == store.skin ? Icon(Icons.check_rounded, color: s.ink) : null,
            onTap: () => guard(context, () => store.saveSkin(e.key)),
          ),
        ),
    ]);
  }
}
