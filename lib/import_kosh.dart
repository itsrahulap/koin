import 'dart:convert';

import 'models.dart';

typedef KoshData = ({List<Account> accounts, List<Category> expense, List<Category> income, List<Budget> budgets, List<Txn> txns, int skipped});

int _colorIndex(Object? argb) {
  final v = (argb as int) & 0xFFFFFF;
  var best = 0, score = 1 << 30;
  for (var i = 0; i < appColors.length; i++) {
    final c = appColors[i].toARGB32();
    final r = ((c >> 16) & 255) - ((v >> 16) & 255), g = ((c >> 8) & 255) - ((v >> 8) & 255), b = (c & 255) - (v & 255);
    final d = r * r + g * g + b * b;
    if (d < score) (best, score) = (i, d);
  }
  return best;
}

int _iconIndex(Object? name) {
  final i = iconNames.indexOf(name as String);
  return i < 0 ? 5 : i;
}

KoshData readKosh(String source) {
  try {
    final j = jsonDecode(source) as Map<String, Object?>;
    if (j['format'] != 'wallet-backup') throw const FormatException('This is not a supported backup file');
    List<Map<String, Object?>> rows(String key) => (j[key] as List).cast<Map<String, Object?>>();

    final accounts = <int, Account>{};
    for (final a in rows('accounts')) {
      final billDay = (a['billDay'] as int?) ?? 0;
      accounts[a['id'] as int] = Account(
          id: 'kosh-a${a['id']}',
          name: a['name'] as String,
          type: a['icon'] == 'card' ? AccountType.card : (a['icon'] == 'cash' ? AccountType.cash : AccountType.bank),
          opening: a['startBalance'] as int,
          last4: (a['cardLast4'] as String?) ?? '',
          statementDay: billDay == 0 ? 1 : billDay,
          dueDay: billDay == 0 ? 1 : billDay,
          icon: _iconIndex(a['icon']),
          color: _colorIndex(a['color']));
    }

    final categories = <int, Category>{};
    final expense = <Category>[], income = <Category>[];
    for (final c in rows('categories')) {
      final looks = (c['subLooks'] as Map?) ?? const {};
      final category = Category(c['name'] as String, _iconIndex(c['icon']), _colorIndex(c['color']), (c['subcategories'] as List).cast<String>(), {
        for (final e in looks.entries) e.key as String: [_iconIndex((e.value as Map)['icon']), _colorIndex((e.value as Map)['color'])],
      });
      categories[c['id'] as int] = category;
      (c['type'] == 'INCOME' ? income : expense).add(category);
    }

    final budgets = <Budget>[];
    for (final b in rows('budgets')) {
      final names = <String>{
        for (final id in (b['categoryIds'] as List?) ?? const []) ?categories[id]?.name,
        for (final s in (b['subcategories'] as List?) ?? const [])
          if (categories[int.parse((s as String).split('/').first)] case final c?) '${c.name}/${s.substring(s.indexOf('/') + 1)}',
      };
      final unit = (b['periodUnit'] as String?) ?? 'Month';
      budgets.add(Budget(
          id: 'kosh-b${b['id']}',
          name: b['name'] as String,
          limit: b['limit'] as int,
          icon: _iconIndex(b['icon']),
          color: _colorIndex(b['color']),
          period: unit == 'One time' ? Period.once : Period.values.byName(unit.toLowerCase()),
          every: (b['periodCount'] as int?) ?? 1,
          start: DateTime.tryParse((b['start'] as String?) ?? ''),
          end: DateTime.tryParse((b['end'] as String?) ?? ''),
          accounts: {for (final id in (b['accountIds'] as List?) ?? const []) ?accounts[id]?.id},
          categories: names));
    }

    final txns = <Txn>[];
    var skipped = 0;
    for (final t in rows('transactions')) {
      final kind = TxnKind.values.byName((t['type'] as String).toLowerCase());
      final from = accounts[t['accountId']], to = accounts[t['toAccountId']];
      if (from == null || (kind == TxnKind.transfer && to == null)) {
        skipped++;
        continue;
      }
      final category = categories[t['categoryId']]?.name ?? 'Other';
      txns.add(Txn(
          id: 'kosh-t${t['id']}',
          kind: kind,
          amount: t['amount'] as int,
          date: DateTime.parse(t['time'] as String),
          accountId: from.id,
          toAccountId: to?.id,
          category: category,
          sub: (t['subcategory'] as String?) ?? '',
          note: (t['note'] as String?) ?? '',
          salary: kind == TxnKind.income && category == 'Salary'));
    }
    return (accounts: accounts.values.toList(), expense: expense, income: income, budgets: budgets, txns: txns, skipped: skipped);
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('This backup file could not be read');
  }
}
