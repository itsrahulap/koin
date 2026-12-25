import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koin/main.dart';
import 'package:koin/models.dart';
import 'package:koin/screens/accounts.dart';
import 'package:koin/screens/activity.dart';
import 'package:koin/screens/add.dart';
import 'package:koin/screens/bills.dart';
import 'package:koin/screens/budgets.dart';
import 'package:koin/screens/card.dart';
import 'package:koin/screens/categories.dart';
import 'package:koin/screens/insights.dart';
import 'package:koin/screens/settings.dart';
import 'package:koin/screens/welcome.dart';
import 'package:koin/store.dart';
import 'package:koin/ui.dart';

void main() {
  testWidgets('render every screen', (tester) async {
    final fonts = '${File(Platform.resolvedExecutable).parent.path.split('/bin/cache/').first}/bin/cache/artifacts/material_fonts';
    await tester.runAsync(() async {
      Future<void> load(String family, List<String> files) async {
        final loader = FontLoader(family);
        for (final f in files) {
          loader.addFont(Future.value(ByteData.sublistView(File('$fonts/$f').readAsBytesSync())));
        }
        await loader.load();
      }

      await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Light.ttf', 'Roboto-Black.ttf']);
      await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
      final symbols = File('/System/Library/Fonts/Apple Symbols.ttf');
      if (symbols.existsSync()) await (FontLoader('Symbols')..addFont(Future.value(ByteData.sublistView(symbols.readAsBytesSync())))).load();
    });
    debugDisableShadows = false;
    tester.view.devicePixelRatio = 1;

    final store = Store();
    await store.markWelcomed();
    for (final b in defaultBudgets()) {
      await store.saveBudget(b);
    }
    final now = DateTime.now();
    for (final (id, name, opening) in [('b1', 'Main bank', 4820000), ('b2', 'Savings bank', 2230000)]) {
      await store.saveAccount(Account(id: id, name: name, type: AccountType.bank, opening: opening));
    }
    await store.saveAccount(Account(id: 'w1', name: 'Cash', type: AccountType.cash, opening: 350000));
    await store.saveAccount(Account(id: 'c1', name: 'Visa', type: AccountType.card, limit: 8000000, statementDay: 15, dueDay: 5, last4: '4821', opening: -650000));
    await store.saveAccount(Account(id: 'c2', name: 'Travel card', type: AccountType.card, limit: 5000000, statementDay: 2, dueDay: 20, opening: -120000));
    var n = 0;
    Future<void> spend(int daysAgo, String account, String category, String sub, int rupees) => store.saveTxn(Txn(id: 't${n++}', kind: TxnKind.expense, amount: rupees * 100, date: DateTime(now.year, now.month, now.day - daysAgo, 12), accountId: account, category: category, sub: sub));
    final food = expenseCategories.first;
    await spend(0, 'b1', food.name, food.subs.firstOrNull ?? '', 420);
    await spend(0, 'c1', 'Shopping', '', 1590);
    await spend(1, 'b2', 'Transport', '', 640);
    await spend(2, 'c1', food.name, '', 860);
    await spend(4, 'b1', 'Housing', '', 3500);
    await spend(7, 'c2', 'Transport', '', 1200);
    await spend(11, 'c1', 'Shopping', '', 2100);
    await spend(16, 'b1', 'Bills', '', 800);
    await spend(34, 'b1', food.name, '', 3900);
    await spend(63, 'b1', 'Shopping', '', 5200);
    await store.saveTxn(Txn(id: 'salary', kind: TxnKind.income, amount: 6500000, date: DateTime(now.year, now.month, 1, 9), accountId: 'b1', category: 'Salary', salary: true));
    await store.saveBill(Bill(id: 'net', name: 'Internet', amount: 99900, due: DateTime(now.year, now.month, now.day + 2), accountId: 'b1'));

    final key = GlobalKey();
    const width = 390.0, height = 844.0;
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    double extra() {
      var most = 0.0;
      for (final s in tester.stateList<ScrollableState>(find.byType(Scrollable))) {
        final p = s.position;
        if (s.axisDirection == AxisDirection.down && p.hasContentDimensions && p.viewportDimension > 300 && p.maxScrollExtent > most) most = p.maxScrollExtent;
      }
      return most;
    }

    Future<void> shoot(String name, Widget screen, {bool pushed = true, Future<void> Function()? act}) async {
      tester.view.physicalSize = const Size(width, height);
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: StoreScope(
          key: ValueKey(name),
          store: store,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: themeOf(skins['pine']!).copyWith(textTheme: themeOf(skins['pine']!).textTheme.apply(fontFamilyFallback: ['Symbols'])),
            initialRoute: pushed ? '/x' : '/',
            routes: {'/': (_) => pushed ? const SizedBox() : screen, if (pushed) '/x': (_) => screen},
          ),
        ),
      ));
      await settle();
      if (act != null) {
        await act();
        await settle();
      }
      var tall = height;
      for (var i = 0; i < 6 && extra() > 0; i++) {
        tall += extra().ceilToDouble();
        tester.view.physicalSize = Size(width, tall);
        await settle();
      }
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('docs/screens/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    await shoot('01-welcome', const WelcomeScreen(), pushed: false);
    await shoot('02-welcome-start', const WelcomeScreen(), pushed: false, act: () => tester.tap(find.text('Continue')));
    await shoot('04-home', const Shell(), pushed: false);
    await shoot('05-banks-and-cards', const BanksScreen());
    await shoot('06-card-stack', const CardStackScreen());
    await shoot('07-card-page', const CardScreen('c1'));
    await shoot('08-edit-bank', const AccountScreen('b1'));
    await shoot('09-edit-card', AccountForm(account: store.account('c1')));
    await shoot('10-add-spend', const AddScreen(amount: 42000));
    await shoot('11-add-income', const AddScreen(kind: TxnKind.income));
    await shoot('12-add-transfer', const AddScreen(kind: TxnKind.transfer));
    await shoot('13-activity', const Shell(), pushed: false, act: () => tester.tap(find.text('Activity')));
    await shoot('14-search', const ActivityScreen(search: true));
    await shoot('15-insights', const Shell(), pushed: false, act: () => tester.tap(find.text('Insights')));
    await shoot('16-category-detail', CategoryDetailScreen(food.name));
    await shoot('17-budgets', const Shell(), pushed: false, act: () => tester.tap(find.text('Budgets').last));
    await shoot('18-budget-view', BudgetScreen(store.budgets.first.id));
    await shoot('19-budget-edit', BudgetForm(budget: store.budgets.first));
    await shoot('20-categories', const CategoriesScreen());
    await shoot('21-category-edit', CategoryForm(TxnKind.expense, name: food.name));
    await shoot('22-bills', const BillsScreen());
    await shoot('23-bill-edit', BillForm(bill: store.bills.first));
    await shoot('24-settings', const SettingsScreen());
    await shoot('25-theme', const ThemeScreen());
    await shoot('26-icon-picker', IconScreen(food.iconIndex, name: food.name));
    await shoot('27-check-balances', const ImportBalances(['b1', 'w1', 'c1']));
    await shoot('28-accounts-cards', const BanksScreen(), act: () => tester.tap(find.text('Cards')));
    debugDisableShadows = true;
    tester.view.reset();
  });
}
