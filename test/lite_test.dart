import 'package:flutter_test/flutter_test.dart';
import 'package:koin/ledger.dart';
import 'package:koin/models.dart';
import 'package:koin/period.dart';
import 'package:koin/screens/add.dart';
import 'package:koin/store.dart';
import 'package:koin/ui.dart';

void main() {
  test('a confirmed or edited due amount replaces the calculated one', () {
    final card = Account(id: 'c', name: 'c', type: AccountType.card, statementDay: 15, dueDay: 5, opening: -1000);
    final today = DateTime(2026, 12, 24);
    final first = cardStatus(card, const [], today);
    expect((first.billed, first.confirmed), (1000, false));
    final edited = card.billed(700, first.statementDate);
    final pay = Txn(kind: TxnKind.transfer, amount: 200, date: DateTime(2026, 12, 20), accountId: 'b', toAccountId: 'c');
    expect((cardStatus(edited, const [], today).billed, cardStatus(edited, [pay], today).billed), (700, 500));
    expect(cardStatus(edited, const [], DateTime(2027, 1, 20)).confirmed, false);
    expect(Account.fromJson(edited.toJson()).dueAmount, 700);
  });
  test('budget picks whole categories or single subcategories', () {
    const c = Category('Food', 0, 0, ['a', 'b']);
    expect(toggleCategory({}, c), {'Food'});
    expect(toggleCategory({'Food'}, c), <String>{});
    expect(toggleCategory({'Food'}, c, 'a'), {'Food/b'});
    expect(toggleCategory({'Food/b'}, c, 'a'), {'Food'});
    expect(toggleCategory({'Food/a'}, c), {'Food'});
  });
  test('bank and card totals, card spend is negative, last source is remembered', () async {
    final store = Store();
    await store.saveAccount(Account(id: 'b', name: 'b', type: AccountType.bank, opening: 1000));
    await store.saveAccount(Account(id: 'c', name: 'c', type: AccountType.card));
    expect(lastSource(store), AccountType.bank);
    await store.saveTxn(Txn(kind: TxnKind.expense, amount: 300, date: DateTime(2026, 12, 1), accountId: 'c'));
    expect((groupTotal(store, AccountType.bank), groupTotal(store, AccountType.cash), groupTotal(store, AccountType.card), lastSource(store)), (1000, 0, -300, AccountType.card));
    expect((money(-485200), parseMoney('4,852.5'), parseMoney('abc')), ('- ₹4,852', 485250, null));
    expect([0, 99900, 100000, 15000000, 123456705].map(money), ['₹0', '₹999', '₹1,000', '₹1,50,000', '₹12,34,567.05']);
  });
  test('chart buckets cover each period', () {
    final at = DateTime(2026, 12, 24);
    int count(Range r) => bucketsOf(Span.of(r, 0, at, at)).length;
    expect((count(Range.day), count(Range.week), count(Range.month), count(Range.year)), (7, 7, 31, 12));
    expect(bucketsOf(Span(Range.all, DateTime(2026, 7, 9), at)).length, 6);
    expect(bucketsOf(Span(Range.all, DateTime(2023, 1, 1), at)).map((b) => b.start.year), [2023, 2024, 2025, 2026]);
  });
  test('imports keep new categories, backups keep the theme', () async {
    final store = Store();
    await store.saveAccount(Account(id: 'b', name: 'b', type: AccountType.bank));
    await store.importAll(const [], [Txn(id: 'x', kind: TxnKind.expense, amount: 1, date: DateTime(2026), accountId: 'b', category: 'Dining', sub: 'Lunch')]);
    expect((store.txns.single.category, store.txns.single.sub), ('Dining', 'Lunch'));
    expect(expenseCategories.singleWhere((c) => c.name == 'Dining').subs, ['Lunch']);
    await store.saveSkin('mono');
    final restored = Store();
    await restored.importBackup(store.exportBackup());
    expect(restored.skin, 'mono');
  });
  test('keypad keeps the amount a valid number and icon words match the icons', () {
    var text = '';
    for (final key in ['.', '5', '0', '1', '.']) {
      text = typed(text, key);
    }
    expect((text, typed(text, '<'), typed('0', '7'), typed('123456789', '1')), ('0.50', '0.5', '7', '123456789'));
    expect(iconWords.split(' ').length, appIcons.length);
  });
}
