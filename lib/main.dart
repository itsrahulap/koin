import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/activity.dart';
import 'screens/add.dart';
import 'screens/budgets.dart';
import 'screens/home.dart';
import 'screens/insights.dart';
import 'screens/welcome.dart';
import 'store.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final Store store;
  try {
    store = await Store.open();
  } catch (e) {
    runApp(MaterialApp(home: Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Koin could not read its data. Do not uninstall the app.\n\n$e'))))));
    return;
  }
  syncIcon(store);
  runApp(KoinApp(store));
}

void syncIcon(Store store) {
  String? sent;
  Future<void> send() async {
    if (sent == store.skin) return;
    sent = store.skin;
    try {
      await const MethodChannel('koin/icon').invokeMethod<void>('set', store.skin);
    } on PlatformException catch (_) {
    } on MissingPluginException catch (_) {}
  }

  store.addListener(send);
  send();
}

class KoinApp extends StatelessWidget {
  const KoinApp(this.store, {super.key});
  final Store store;
  @override
  Widget build(BuildContext context) => StoreScope(
        store: store,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => MaterialApp(
            title: 'Koin',
            debugShowCheckedModeBanner: false,
            theme: themeOf(skins[store.skin] ?? skins.values.first),
            home: store.welcomed || store.accounts.isNotEmpty ? const Shell() : const WelcomeScreen(),
          ),
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    const tabs = [(Icons.grid_view_rounded, 'Home'), (Icons.format_list_bulleted_rounded, 'Activity'), (Icons.pie_chart_rounded, 'Insights'), (Icons.track_changes_rounded, 'Budgets')];
    Widget tab(int i) {
      final color = i == _tab ? s.onHero : s.onHero.withValues(alpha: 0.55);
      return Expanded(
        child: Semantics(
          selected: i == _tab,
          button: true,
          child: InkWell(
            onTap: () => setState(() => _tab = i),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                AnimatedScale(scale: i == _tab ? 1.2 : 1, duration: motion(context, 250), curve: Curves.easeOutBack, child: Icon(tabs[i].$1, color: color, size: 22)),
                const SizedBox(height: 4),
                Text(tabs[i].$2, maxLines: 1, style: TextStyle(fontSize: 11, color: color, fontWeight: i == _tab ? FontWeight.w700 : null)),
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
        body: switch (_tab) { 0 => const HomeScreen(), 1 => const ActivityScreen(), 2 => const InsightsScreen(), _ => const BudgetsScreen() },
        bottomNavigationBar: Material(
          color: s.hero,
          child: SafeArea(
            top: false,
            child: Row(children: [
              tab(0),
              tab(1),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: IconButton(
                  tooltip: 'Add spend',
                  style: IconButton.styleFrom(backgroundColor: s.b, foregroundColor: onTint, fixedSize: const Size.square(52)),
                  onPressed: () => addEntry(context),
                  icon: const Icon(Icons.add_rounded),
                ),
              ),
              tab(2),
              tab(3),
            ]),
          ),
        ),
      ),
    );
  }
}
