import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../import_csv.dart';
import '../import_kosh.dart';
import '../ledger.dart';
import '../models.dart';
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
        final kosh = RegExp(r'"format"\s*:\s*"wallet-backup"').hasMatch(text);
        if (!kosh && store.txns.isNotEmpty && !(context.mounted && await confirm(context, 'Restoring replaces anything you changed since this backup was made.', 'Restore'))) return;
        added = kosh ? await store.importKosh(readKosh(text)) : await store.importBackup(text);
      } else {
        final data = readTrackWallet(text, store.accounts);
        final used = {for (final t in store.txns) ...[t.accountId, t.toAccountId]};
        final had = {for (final a in store.accounts) if (a.opening != 0 || used.contains(a.id)) a.id};
        added = await store.importAll(data.accounts, data.txns, openings: data.openings, byContent: true);
        final unset = [for (final a in data.accounts) if (!had.contains(a.id) && !data.openings.containsKey(a.id) && store.account(a.id) != null) a.id];
        if (unset.isNotEmpty && context.mounted) await push(context, ImportBalances(unset));
      }
      message = 'Imported $added entries';
    } on FormatException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Could not import that file';
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _export(BuildContext context, {bool csv = false}) async {
    final store = context.store;
    final messenger = ScaffoldMessenger.of(context);
    String? message;
    try {
      final day = DateTime.now().toIso8601String().substring(0, 10);
      final saved = await const MethodChannel('koin/files').invokeMethod<bool>('save', {
        'name': 'koin-$day.${csv ? 'csv' : 'json'}',
        'type': csv ? 'text/csv' : 'application/json',
        'content': csv ? writeCsv(store.accounts, store.txns) : store.exportBackup(),
      });
      if (saved == true) message = csv ? 'Spreadsheet saved' : 'Backup saved';
    } catch (_) {
      message = 'Could not save the file';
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
        if (Theme.of(context).platform != TargetPlatform.iOS) (Icons.table_chart_rounded, 'Export spreadsheet (CSV)', () => _export(context, csv: true)),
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

class ImportBalances extends StatefulWidget {
  const ImportBalances(this.ids, {super.key});
  final List<String> ids;
  @override
  State<ImportBalances> createState() => _ImportBalancesState();
}

class _ImportBalancesState extends State<ImportBalances> {
  final _fields = <String, TextEditingController>{};
  final _shown = <String, String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = context.store;
    for (final a in store.accounts.where((a) => widget.ids.contains(a.id))) {
      _fields.putIfAbsent(a.id, () {
        final now = balanceNow(a, store.txns);
        return TextEditingController(text: _shown[a.id] = plain(isCard(a) ? -now : now));
      });
    }
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final store = context.store;
    for (final e in _fields.entries) {
      final a = store.account(e.key)!;
      if (e.value.text == _shown[e.key]) continue;
      final entered = parseMoney(e.value.text);
      if (entered == null) return toast(context, 'Enter a number for ${a.label}');
      final target = isCard(a) ? -entered.abs() : entered;
      final opening = a.opening + target - balanceNow(a, store.txns);
      if (!await guard(context, () => store.saveAccount(Account.fromJson({...a.toJson(), 'opening': opening})))) return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Sheet(
      title: 'Check balances',
      close: true,
      bottom: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton('Done', onTap: _save)),
      children: [
        Text('The file has no opening balances. Type what each account shows today.', style: TextStyle(color: context.skin.mute)),
        const SizedBox(height: 16),
        for (final e in _fields.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              controller: e.value,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              inputFormatters: moneyInput,
              decoration: InputDecoration(labelText: '${store.account(e.key)!.label} · ${isCard(store.account(e.key)!) ? 'amount owed' : 'balance'}'),
            ),
          ),
      ],
    );
  }
}
