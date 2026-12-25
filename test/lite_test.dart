import 'package:flutter_test/flutter_test.dart';
import 'package:koin/models.dart';
import 'package:koin/store.dart';
import 'package:koin/ui.dart';

void main() {
  test('bank and card totals, card spend is negative, last source is remembered', () async {
    final store = Store();
    await store.saveAccount(Account(id: 'b', name: 'b', type: AccountType.bank, opening: 1000));
    await store.saveAccount(Account(id: 'c', name: 'c', type: AccountType.card));
    expect(lastPaidByCard(store), false);
    await store.saveTxn(Txn(kind: TxnKind.expense, amount: 300, date: DateTime(2026, 12, 1), accountId: 'c'));
    expect((groupTotal(store, false), groupTotal(store, true), lastPaidByCard(store)), (1000, -300, true));
    expect((money(-485200), parseMoney('4,852.5'), parseMoney('abc')), ('- ₹4 852', 485250, null));
  });
}
