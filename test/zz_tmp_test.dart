import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koin/main.dart';
import 'package:koin/models.dart';
import 'package:koin/screens/accounts.dart';
import 'package:koin/screens/activity.dart';
import 'package:koin/screens/add.dart';
import 'package:koin/screens/budgets.dart';
import 'package:koin/screens/card.dart';
import 'package:koin/screens/home.dart';
import 'package:koin/screens/insights.dart';
import 'package:koin/screens/welcome.dart';
import 'package:koin/store.dart';
import 'package:koin/ui.dart';

void main() {
  testWidgets('screens', (tester) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    final store = Store();
    for (final b in defaultBudgets()) {
      await store.saveBudget(b);
    }
    await store.saveAccount(Account(id: 'b', name: 'Bank', type: AccountType.bank, opening: 5000000));
    await store.saveAccount(Account(id: 'c', name: 'Card', type: AccountType.card, limit: 8000000, opening: -980000));
    await store.saveAccount(Account(id: 'd', name: 'Card two', type: AccountType.card));
    await store.saveTxn(Txn(kind: TxnKind.expense, amount: 120000, date: DateTime.now(), accountId: 'c', category: 'Housing'));
    for (final (i, screen) in <Widget>[const Shell(), const WelcomeScreen(), const HomeScreen(), const BanksScreen(), const CardStackScreen(), const CardScreen('c'), const AddScreen(), const ActivityScreen(), const InsightsScreen(), const BudgetsScreen()].indexed) {
      await tester.pumpWidget(StoreScope(key: ValueKey(i), store: store, child: MaterialApp(theme: themeOf(skins['pine']!), home: screen)));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      if (find.byType(PageView).evaluate().isNotEmpty) {
        await tester.drag(find.byType(PageView).first, const Offset(-300, 0));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull, reason: 'screen $i');
    }
    tester.view.reset();
  });
}
