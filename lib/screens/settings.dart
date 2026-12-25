import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../import_csv.dart';
import '../import_kosh.dart';
import '../ledger.dart';
import '../models.dart';
import '../period.dart';
import '../ui.dart';
import 'accounts.dart';
import 'bills.dart';
import 'categories.dart';

Future<void> importFile(BuildContext context) async {
  final store = context.store;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  String message;
  try {
    final file = await openFile();
    if (file == null) return;
    final text = await file.readAsString();
    final int added;
    var skipped = 0;
    if (text.trimLeft().startsWith('{')) {
      final kosh = RegExp(r'"format"\s*:\s*"wallet-backup"').hasMatch(text);
      if (!kosh && store.txns.isNotEmpty && !(context.mounted && await confirm(context, 'Everything in this backup overwrites what you have now. Entries added since it was made are kept.', 'Restore'))) return;
      if (kosh) {
        final data = readKosh(text);
        skipped = data.skipped;
        added = await store.importKosh(data);
      } else {
        added = await store.importBackup(text);
      }
    } else {
      final data = readTrackWallet(text, store.accounts);
      final used = {for (final t in store.txns) ...[t.accountId, t.toAccountId]};
      final had = {for (final a in store.accounts) if (a.opening != 0 || used.contains(a.id)) a.id};
      added = await store.importAll(data.accounts, data.txns, openings: data.openings, byContent: true);
      final unset = [for (final a in data.accounts) if (!had.contains(a.id) && !data.openings.containsKey(a.id) && store.account(a.id) != null) a.id];
      if (unset.isNotEmpty) await navigator.push(MaterialPageRoute<void>(builder: (_) => ImportBalances(unset)));
    }
    await store.markWelcomed();
    message = skipped == 0 ? 'Imported $added entries' : 'Imported $added entries. Skipped $skipped with a missing account.';
  } on FormatException catch (e) {
    message = e.message;
  } catch (_) {
    message = 'Could not import that file';
  }
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
      if (saved == true) {
        if (!csv) await store.markBackup(DateTime.now());
        message = '${csv ? 'Spreadsheet' : 'Backup'} saved. It is not password protected.';
      }
    } catch (_) {
      message = 'Could not save the file';
    }
    if (message != null) messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _erase(BuildContext context) async {
    final store = context.store, navigator = Navigator.of(context);
    final word = await askText(context, 'Type ERASE to delete everything');
    if (word?.toUpperCase() != 'ERASE' || !context.mounted) return;
    if (await guard(context, store.eraseAll)) navigator.popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.skin, last = context.store.lastBackup;
    final days = last == null ? 0 : DateTime.now().difference(last).inDays;
    final backup = last == null ? 'Never backed up' : 'Last backup ${days == 0 ? 'today' : '$days ${days == 1 ? 'day' : 'days'} ago'}';
    return Sheet(title: 'Settings', children: [
      const Center(child: Logo(size: 72)),
      const SizedBox(height: 16),
      for (final (i, (icon, label, tap)) in [
        (Icons.palette_rounded, 'Theme', () => push(context, const ThemeScreen())),
        (Icons.account_balance_rounded, 'Accounts', () => push(context, const BanksScreen())),
        (Icons.category_rounded, 'Categories', () => push(context, const CategoriesScreen())),
        (Icons.receipt_long_rounded, 'Bills', () => push(context, const BillsScreen())),
        (Icons.repeat_rounded, 'Repeating entries', () => push(context, const RepeatsScreen())),
        (Icons.upload_file_rounded, 'Import data', () => importFile(context)),
        (Icons.download_rounded, 'Export backup', () => _export(context)),
        (Icons.table_chart_rounded, 'Export spreadsheet (CSV)', () => _export(context, csv: true)),
        (Icons.delete_forever_rounded, 'Erase all data', () => _erase(context)),
      ].indexed)
        Item(boxed: true, icon: icon, tint: s.tints[i % 4], title: label, sub: label == 'Export backup' ? backup : '', onTap: tap),
    ]);
  }
}

class RepeatsScreen extends StatelessWidget {
  const RepeatsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    return Sheet(title: 'Repeating entries', children: [
      if (store.recurring.isEmpty) Text('Nothing repeats yet. When you add an entry, tap "No repeat" to change it.', style: TextStyle(color: s.mute)),
      for (final (i, r) in store.recurring.indexed)
        Item(
          boxed: true,
          icon: Icons.repeat_rounded,
          tint: s.tints[i % 4],
          title: r.note.isNotEmpty ? r.note : (r.kind == TxnKind.transfer ? 'Transfer' : r.category),
          sub: r.next == null ? 'Finished' : 'Next ${dayText(r.next!)} · every ${r.every == 1 ? r.unit.name : '${r.every} ${r.unit.name}s'}',
          value: money(r.amount),
          onTap: () async {
            if (await confirm(context, 'Stop this repeat? Entries already added are kept.', 'Stop') && context.mounted) await guard(context, () => store.deleteRecurring(r.id));
          },
        ),
    ]);
  }
}

class ThemeScreen extends StatefulWidget {
  const ThemeScreen({super.key});
  @override
  State<ThemeScreen> createState() => _ThemeScreenState();
}

class _ThemeScreenState extends State<ThemeScreen> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    final key = _picked ?? (skins.containsKey(store.look) ? store.look : skins.keys.first);
    final look = skins[key]!;

    Widget block(Color color, double height, {double? width}) => Container(width: width, height: height, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height > 20 ? 14 : 5)));

    return Sheet(
      title: 'Theme',
      bottom: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton(key == store.skin ? 'Using ${look.label}' : 'Use ${look.label}', onTap: key == store.skin ? null : () => guard(context, () => store.saveSkin(key)))),
      children: [
        Center(
          child: Container(
            width: 220,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: look.sheet, borderRadius: BorderRadius.circular(30), border: Border.all(color: s.line, width: 2)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                color: look.hero,
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Logo(size: 28, skin: key),
                  const SizedBox(height: 10),
                  Text('Okay, you spent', style: TextStyle(fontSize: 11, color: look.heroMute)),
                  Text('₹12,450', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: look.onHero)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
                  Row(spacing: 8, children: [for (final c in [look.a, look.b, look.d]) Expanded(child: block(c, 56))]),
                  block(look.soft, 44),
                  block(look.soft, 44),
                  block(look.btn, 36),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          title: const Text('Follow phone light or dark'),
          subtitle: const Text('Pine by day, Dark by night'),
          value: store.skin == 'auto',
          onChanged: (on) {
            setState(() => _picked = null);
            guard(context, () => store.saveSkin(on ? 'auto' : store.look));
          },
        ),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final e in skins.entries)
            Semantics(
              button: true,
              selected: e.key == key,
              label: e.value.label,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => setState(() => _picked = e.key),
                child: Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: e.key == key ? s.ink : Colors.transparent, width: 2)),
                  child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: e.value.hero)),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        Text(look.label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        Text('Changes colours, the logo and the home screen icon.', textAlign: TextAlign.center, style: TextStyle(color: s.mute)),
      ],
    );
  }
}

class ImportBalances extends StatefulWidget {
  const ImportBalances(this.ids, {super.key});
  final List<String> ids;
  @override
  State<ImportBalances> createState() => _ImportBalancesState();
}

class _ImportBalancesState extends State<ImportBalances> {
  final _checked = <String>{};

  Future<void> _edit(Account a) async {
    final store = context.store;
    final now = balanceNow(a, store.txns);
    final shown = plain(isCard(a) ? -now : now);
    var value = shown;
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('${a.label} · ${isCard(a) ? 'amount owed' : 'balance'}'),
        content: TextFormField(initialValue: value, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), inputFormatters: moneyInput, onChanged: (v) => value = v, decoration: const InputDecoration(prefixText: '₹ ')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, value), child: const Text('Save')),
        ],
      ),
    );
    if (text == null || !mounted) return;
    if (text == shown) return setState(() => _checked.add(a.id));
    final entered = parseMoney(text);
    if (entered == null) return toast(context, 'Enter a number for ${a.label}');
    final target = isCard(a) ? -entered : entered;
    final opening = a.opening + target - balanceNow(a, store.txns);
    if (await guard(context, () => store.saveAccount(Account.fromJson({...a.toJson(), 'opening': opening}))) && mounted) setState(() => _checked.add(a.id));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.skin, store = context.store;
    return Sheet(
      title: 'Check balances',
      close: true,
      bottom: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 12), child: BigButton('Done', onTap: () => Navigator.pop(context))),
      children: [
        Text('Worked out from your file.', style: TextStyle(color: s.mute)),
        const SizedBox(height: 16),
        for (final a in store.accounts.where((a) => widget.ids.contains(a.id)))
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: s.soft, borderRadius: BorderRadius.circular(20)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${a.label} · ${isCard(a) ? 'amount owed' : 'balance'}', style: TextStyle(fontSize: 12, color: s.mute)),
              Text(money(isCard(a) ? -balanceNow(a, store.txns) : balanceNow(a, store.txns)), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Row(spacing: 10, children: [
                if (_checked.contains(a.id))
                  Row(spacing: 6, children: [Icon(Icons.check_circle_rounded, color: s.good, size: 18), const Text('Checked')])
                else
                  FilledButton(style: FilledButton.styleFrom(backgroundColor: s.btn, foregroundColor: s.onBtn), onPressed: () => setState(() => _checked.add(a.id)), child: const Text('Looks right')),
                TextButton(onPressed: () => _edit(a), child: const Text('Edit')),
              ]),
            ]),
          ),
      ],
    );
  }
}
