import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' show join;
import 'package:sqflite/sqflite.dart';

import 'screens/activity.dart';
import 'screens/add.dart';
import 'screens/budgets.dart';
import 'screens/home.dart';
import 'screens/insights.dart';
import 'screens/welcome.dart';
import 'models.dart';
import 'store.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final Store store;
  try {
    store = await Store.open();
    await store.runRecurring();
  } catch (e) {
    runApp(MaterialApp(home: LoadError('$e')));
    return;
  }
  syncIcon(store);
  runApp(KoinApp(store));
}

class LoadError extends StatelessWidget {
  const LoadError(this.error, {super.key});
  final String error;

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var message = 'Could not save the copy';
    try {
      final db = await openDatabase(join(await getDatabasesPath(), 'koin.db'), readOnly: true);
      final rows = await db.query('records');
      final saved = await const MethodChannel('koin/files').invokeMethod<bool>('save', {'name': 'koin-raw-data.json', 'type': 'application/json', 'content': jsonEncode(rows)});
      if (saved != true) return;
      message = 'Copy saved';
    } catch (_) {}
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Builder(builder: (context) => ListView(shrinkWrap: true, padding: const EdgeInsets.all(24), children: [
                Text('Koin could not read its data. Do not uninstall the app.\n\n$error'),
                const SizedBox(height: 24),
                const FilledButton(onPressed: main, child: Text('Try again')),
                TextButton(onPressed: () => _copy(context), child: const Text('Save a copy of my data')),
              ])),
        ),
      );
}

void syncIcon(Store store) {
  String? sent;
  Future<void> send() async {
    if (sent == store.look) return;
    sent = store.look;
    try {
      await const MethodChannel('koin/icon').invokeMethod<void>('set', store.look);
    } on PlatformException catch (_) {
    } on MissingPluginException catch (_) {}
  }

  store.addListener(send);
  send();
}

class KoinApp extends StatefulWidget {
  const KoinApp(this.store, {super.key});
  final Store store;
  @override
  State<KoinApp> createState() => _KoinAppState();
}

class _KoinAppState extends State<KoinApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (widget.store.skin == 'auto') widget.store.refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.store.runRecurring().catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return StoreScope(
      store: store,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) => MaterialApp(
          title: 'Koin',
          debugShowCheckedModeBanner: false,
          theme: themeOf(skins[store.look] ?? skins.values.first),
          home: store.welcomed || store.accounts.any((a) => a.type != AccountType.cash) ? const Shell() : const WelcomeScreen(),
        ),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  var _tab = 0;
  final _seen = {0};

  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    const tabs = [(Icons.grid_view_outlined, 'Home'), (Icons.format_list_bulleted_rounded, 'Activity'), (Icons.pie_chart_outline_rounded, 'Insights'), (Icons.track_changes_rounded, 'Budgets')];
    final light = s.onHero != Colors.white;
    final accent = tabAccent(context);
    Widget tab(int i) {
      final color = i == _tab ? accent : Colors.white.withValues(alpha: 0.65);
      return Expanded(
        child: Semantics(
          selected: i == _tab,
          button: true,
          child: InkWell(
            onTap: () => setState(() {
              _tab = i;
              _seen.add(i);
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(tabs[i].$1, color: color, size: 24, semanticLabel: shortScreen(context) ? tabs[i].$2 : null),
                if (!shortScreen(context)) ...[
                  const SizedBox(height: 5),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(tabs[i].$2, maxLines: 1, style: TextStyle(fontSize: 11, color: color, fontWeight: i == _tab ? FontWeight.w700 : null))),
                ],
              ]),
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _tab = 0);
      },
      child: Scaffold(
        body: IndexedStack(index: _tab, children: [
          for (final (i, page) in const [HomeScreen(), ActivityScreen(), InsightsScreen(), BudgetsScreen()].indexed) _seen.contains(i) ? page : const SizedBox.shrink(),
        ]),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, shortScreen(context) ? 2 : 6, 14, shortScreen(context) ? 2 : 10),
            child: Material(
              color: light ? s.btn : s.hero,
              borderRadius: BorderRadius.circular(28),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(children: [
                  tab(0),
                  tab(1),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: shortScreen(context) ? 2 : 8),
                    child: IconButton(
                      tooltip: 'Add spend',
                      style: IconButton.styleFrom(backgroundColor: accent, foregroundColor: onTint, fixedSize: Size.square(shortScreen(context) ? 40 : 56)),
                      onPressed: () => addEntry(context),
                      icon: const Icon(Icons.add_rounded, size: 28),
                    ),
                  ),
                  tab(2),
                  tab(3),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
