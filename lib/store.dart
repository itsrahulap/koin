import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'import_kosh.dart';
import 'ledger.dart';
import 'models.dart';

class BackupPlan {
  BackupPlan(this.accounts, this.txns, this.expense, this.income, this.missing);
  final List<Account> accounts;
  final List<Txn> txns;
  final List<Category> expense, income;
  final List<String> missing;
}

String _entry((String, String) e) => '${e.$1}/${e.$2}';

class Store extends ChangeNotifier {
  Store([this._db]) {
    expenseCategories = [...defaultExpenseCategories];
    incomeCategories = [...defaultIncomeCategories];
  }
  final Database? _db;
  final Map<String, Account> _accounts = {};
  final Map<String, Txn> _txns = {};
  final Map<String, Bill> _bills = {};
  final Map<String, Budget> _budgets = {};
  final Map<String, Recurring> _recurring = {};
  ThemeMode themeMode = ThemeMode.dark;
  List<String> homeOrder = ['balance', 'accounts', 'cashFlow', 'categories', 'budgets'];
  Set<String> homeHidden = {};
  Set<String> balanceAccounts = {};
  List<String> accountOrder = [];
  List<String> budgetOrder = [];
  List<String> widgetBudgets = [];
  List<String> searches = [];
  String skin = 'pine';
  DateTime? lastBackup;
  bool welcomed = false;
  List<Txn>? _sorted;
  Batch? _batch;
  var _grouped = false;

  String get look => skin != 'auto' ? skin : (PlatformDispatcher.instance.platformBrightness == Brightness.dark ? 'dark' : 'pine');

  void refresh() => notifyListeners();

  @override
  void notifyListeners() {
    _sorted = null;
    super.notifyListeners();
  }

  static Future<Store> open() async {
    final db = await openDatabase(join(await getDatabasesPath(), 'koin.db'), version: 1,
        onCreate: (db, _) => db.execute('CREATE TABLE records (kind TEXT, id TEXT, json TEXT, PRIMARY KEY (kind, id))'));
    final store = Store(db);
    final rows = await db.query('records');
    store._apply(rows);
    if (store.accountsOf(AccountType.cash).isEmpty) await store.saveAccount(Account(id: 'cash', name: 'Cash', type: AccountType.cash));
    if (!rows.any((r) => r['kind'] == 'categories') && store._txns.isNotEmpty) {
      store._addCategoriesOf(store._txns.values, expenseCategories, incomeCategories);
      await store._saveCategories();
    }
    return store;
  }

  void _apply(List<Map<String, Object?>> rows) {
    for (final row in [...rows.where((r) => r['kind'] == 'categories'), ...rows.where((r) => r['kind'] != 'categories')]) {
      final j = jsonDecode(row['json'] as String) as Map<String, Object?>;
      final id = row['id'] as String;
      switch (row['kind']) {
        case 'setting' when id == 'skin':
          skin = j['skin'] as String;
        case 'setting' when id == 'welcomed':
          welcomed = true;
        case 'setting' when id == 'backup':
          lastBackup = DateTime.parse(j['at'] as String);
        case 'categories':
          List<Category> read(String key) => [for (final c in j[key] as List) Category.fromJson(c as Map<String, Object?>)];
          expenseCategories = read('expense');
          incomeCategories = read('income');
        case 'account':
          _accounts[id] = Account.fromJson(j);
        case 'txn':
          _txns[id] = Txn.fromJson(j);
        case 'bill':
          _bills[id] = Bill.fromJson(j);
        case 'budget':
          _budgets[id] = Budget.fromJson(j);
        case 'recurring':
          _recurring[id] = Recurring.fromJson(j);
        case 'setting' when id == 'accounts':
          accountOrder = (j['order'] as List).cast<String>();
        case 'setting' when id == 'budgetOrder':
          budgetOrder = (j['order'] as List).cast<String>();
        case 'setting' when id == 'searches':
          searches = (j['words'] as List).cast<String>();
        case 'setting' when id == 'widget':
          widgetBudgets = (j['budgets'] as List).cast<String>();
        case 'setting' when id == 'theme':
          themeMode = ThemeMode.values.byName(j['theme'] as String);
        case 'setting' when id == 'home':
          homeOrder = (j['order'] as List).cast<String>();
          homeHidden = (j['hidden'] as List).cast<String>().toSet();
          balanceAccounts = (j['accounts'] as List).cast<String>().toSet();
      }
    }
  }

  Future<void> _reload() async {
    final db = _db;
    if (db == null) return;
    final rows = await db.query('records');
    final blank = Store();
    for (final map in [_accounts, _txns, _bills, _budgets, _recurring]) {
      map.clear();
    }
    themeMode = blank.themeMode;
    homeOrder = blank.homeOrder;
    homeHidden = blank.homeHidden;
    balanceAccounts = blank.balanceAccounts;
    accountOrder = blank.accountOrder;
    budgetOrder = blank.budgetOrder;
    searches = blank.searches;
    widgetBudgets = blank.widgetBudgets;
    skin = blank.skin;
    welcomed = blank.welcomed;
    lastBackup = blank.lastBackup;
    _apply(rows);
    notifyListeners();
  }

  List<Account> get accounts => [
        for (final id in accountOrder) ?_accounts[id],
        ..._accounts.values.where((a) => !accountOrder.contains(a.id)),
      ];
  List<Txn> get txns => _sorted ??= List.unmodifiable(_txns.values.toList()..sort((a, b) => b.date.compareTo(a.date)));
  List<Bill> get bills => _bills.values.toList()..sort((a, b) => a.due.compareTo(b.due));
  List<Budget> get budgets => [
        for (final id in budgetOrder) ?_budgets[id],
        ..._budgets.values.where((b) => !budgetOrder.contains(b.id)),
      ];
  List<Recurring> get recurring {
    final far = DateTime(9999);
    return _recurring.values.toList()..sort((a, b) => (a.next ?? far).compareTo(b.next ?? far));
  }
  Account? account(String? id) => _accounts[id];
  List<Account> accountsOf(AccountType type) => accounts.where((a) => a.type == type).toList();

  Future<void> _put(String kind, String id, Map<String, Object?> json) async {
    notifyListeners();
    final row = {'kind': kind, 'id': id, 'json': jsonEncode(json)};
    if (_grouped) return _batch?.insert('records', row, conflictAlgorithm: ConflictAlgorithm.replace);
    try {
      await _db?.insert('records', row, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (_) {
      await _reload();
      rethrow;
    }
  }

  Future<void> _remove(String kind, String id) async {
    notifyListeners();
    if (_grouped) return _batch?.delete('records', where: 'kind = ? AND id = ?', whereArgs: [kind, id]);
    try {
      await _db?.delete('records', where: 'kind = ? AND id = ?', whereArgs: [kind, id]);
    } catch (_) {
      await _reload();
      rethrow;
    }
  }

  Future<void> _atomically(Future<void> Function() work) async {
    if (_grouped) return work();
    try {
      _batch = _db?.batch();
      _grouped = true;
      await work();
      final batch = _batch;
      _batch = null;
      _grouped = false;
      await batch?.commit(noResult: true);
    } catch (_) {
      _batch = null;
      _grouped = false;
      await _reload();
      rethrow;
    }
  }

  Future<void> moveAccount(int from, int to) {
    final ids = [for (final a in accounts) a.id];
    ids.insert(to, ids.removeAt(from));
    return _saveAccountOrder(ids);
  }

  Future<void> _saveAccountOrder(List<String> ids) {
    accountOrder = ids;
    return _put('setting', 'accounts', {'order': ids});
  }

  Future<void> moveBudget(String id, String target) {
    final ids = [for (final b in budgets) b.id];
    final to = ids.indexOf(target);
    ids.remove(id);
    ids.insert(to, id);
    return _saveBudgetOrder(ids);
  }

  Future<void> _saveBudgetOrder(List<String> ids) {
    budgetOrder = ids;
    return _put('setting', 'budgetOrder', {'order': ids});
  }

  Future<void> moveCategory(TxnKind kind, int from, int to) {
    final list = categoriesOf(kind);
    list.insert(to, list.removeAt(from));
    return _saveCategories();
  }

  Future<void> saveAccount(Account a) {
    _accounts[a.id] = a;
    return _put('account', a.id, a.toJson());
  }

  bool _accountUsed(String id) =>
      _txns.values.any((t) => t.accountId == id || t.toAccountId == id) || _bills.values.any((b) => b.accountId == id) || _recurring.values.any((r) => r.accountId == id || r.toAccountId == id) || _budgets.values.any((b) => b.accounts.contains(id));

  Future<bool> deleteAccount(String id) async {
    if (_accountUsed(id)) return false;
    await _atomically(() async {
      _accounts.remove(id);
      await _remove('account', id);
      if (balanceAccounts.contains(id)) await saveHome(accounts: {...balanceAccounts}..remove(id));
    });
    return true;
  }

  Txn _matched(Txn t, List<Category> expense, List<Category> income, {bool keep = false}) {
    if (t.kind == TxnKind.transfer) return t;
    bool same(String a, String b) => a.trim().toLowerCase() == b.trim().toLowerCase();
    final found = (t.kind == TxnKind.income ? income : expense).where((c) => same(c.name, t.category)).firstOrNull;
    final category = found?.name ?? (keep && t.category.trim().isNotEmpty ? t.category.trim() : 'Other');
    final sub = found?.subs.where((s) => same(s, t.sub)).firstOrNull ?? (keep ? t.sub.trim() : '');
    if (category == t.category && sub == t.sub) return t;
    return Txn(id: t.id, kind: t.kind, amount: t.amount, date: t.date, accountId: t.accountId, toAccountId: t.toAccountId, category: category, sub: sub, note: t.note, salary: t.salary);
  }

  Future<int> importAll(List<Account> accounts, List<Txn> txns, {Map<String, int> openings = const {}, bool byContent = false}) async {
    final known = {for (final id in _txns.keys) id.toLowerCase()};
    String key(Txn t) => '${t.kind.name}|${t.amount}|${t.date.millisecondsSinceEpoch}|${t.accountId}|${t.toAccountId}';
    final have = <String, int>{};
    if (byContent) {
      final incoming = {for (final t in txns) t.id.toLowerCase()};
      for (final t in _txns.values.where((t) => !incoming.contains(t.id.toLowerCase()))) {
        have[key(t)] = (have[key(t)] ?? 0) + 1;
      }
    }
    final expense = [...expenseCategories], income = [...incomeCategories];
    final fresh = <Txn>[];
    for (final t in txns.where((t) => !known.contains(t.id.toLowerCase()))) {
      if ((have[key(t)] ?? 0) > 0) {
        have[key(t)] = have[key(t)]! - 1;
        continue;
      }
      final matched = _matched(t, expense, income, keep: true);
      _addCategoriesOf([matched], expense, income);
      fresh.add(matched);
    }
    final needed = {for (final t in fresh) ...[t.accountId, t.toAccountId]};
    await _atomically(() async {
      for (final a in accounts) {
        final opening = openings[a.id];
        final fits = opening != null && (!_accounts.containsKey(a.id) || (a.opening == 0 && !_accountUsed(a.id)));
        if (fits) {
          await saveAccount(Account.fromJson({...a.toJson(), 'opening': opening}));
        } else if (!_accounts.containsKey(a.id) && needed.contains(a.id)) {
          await saveAccount(a);
        }
      }
      for (final t in fresh) {
        await saveTxn(t);
      }
      expenseCategories = expense;
      incomeCategories = income;
      await _saveCategories();
    });
    return fresh.length;
  }

  void _addCategoriesOf(Iterable<Txn> txns, List<Category> expense, List<Category> income) {
    for (final t in txns.where((t) => t.kind != TxnKind.transfer)) {
      final list = t.kind == TxnKind.income ? income : expense;
      final i = list.indexWhere((c) => c.name == t.category);
      if (i < 0) {
        list.add(Category(t.category, 5, 5, [if (t.sub.isNotEmpty) t.sub]));
      } else if (t.sub.isNotEmpty && !list[i].subs.contains(t.sub)) {
        list[i] = list[i].copyWith(subs: [...list[i].subs, t.sub]);
      }
    }
  }

  List<Category> categoriesOf(TxnKind kind) => kind == TxnKind.income ? incomeCategories : expenseCategories;

  Future<void> _saveCategories() =>
      _put('categories', 'all', {'expense': [for (final c in expenseCategories) c.toJson()], 'income': [for (final c in incomeCategories) c.toJson()]});

  Future<void> saveCategory(TxnKind kind, int? index, Category c) => _atomically(() async {
    final list = categoriesOf(kind);
    if (index == null) {
      list.add(c);
      return _saveCategories();
    }
    final old = list[index].name;
    list[index] = c;
    if (old != c.name) await _recategorize(kind, (category, sub) => category == old ? (c.name, sub) : (category, sub));
    await _saveCategories();
  });

  Future<void> renameSub(TxnKind kind, int index, String from, String to) => _atomically(() async {
    final list = categoriesOf(kind);
    final name = list[index].name;
    list[index] = list[index].copyWith(
        subs: [for (final s in list[index].subs) s == from ? to : s],
        styles: {for (final e in list[index].styles.entries) e.key == from ? to : e.key: e.value});
    await _recategorize(kind, (category, sub) => category == name && sub == from ? (category, to) : (category, sub));
    await _saveCategories();
  });

  Future<void> _recategorize(TxnKind kind, (String, String) Function(String category, String sub) change, {bool budgets = true}) async {
    for (final t in _txns.values.where((t) => t.kind == kind).toList()) {
      final (category, sub) = change(t.category, t.sub);
      if (category == t.category && sub == t.sub) continue;
      await saveTxn(Txn(id: t.id, kind: t.kind, amount: t.amount, date: t.date, accountId: t.accountId, toAccountId: t.toAccountId, category: category, sub: sub, note: t.note, salary: t.salary));
    }
    for (final r in _recurring.values.where((r) => r.kind == kind).toList()) {
      final (category, sub) = change(r.category, r.sub);
      if (category != r.category || sub != r.sub) await saveRecurring(r.copyWith(category: category, sub: sub));
    }
    if (kind != TxnKind.expense || !budgets) return;
    for (final b in _budgets.values.toList()) {
      final next = {
        for (final entry in b.categories)
          if (entry.split('/') case [final category, final sub]) _entry(change(category, sub)) else change(entry, '').$1
      };
      if (next.length == b.categories.length && next.containsAll(b.categories)) continue;
      await saveBudget(b.withCategories(next));
    }
  }

  Future<void> deleteCategory(TxnKind kind, int index) => _atomically(() async {
    final name = categoriesOf(kind).removeAt(index).name;
    await _moveAway(kind, (category, sub) => category == name, ('Other', ''), dropEmpty: true);
    await _saveCategories();
  });

  Future<void> deleteSub(TxnKind kind, int index, String name) => _atomically(() async {
    final list = categoriesOf(kind);
    final parent = list[index].name;
    list[index] = list[index].copyWith(subs: [...list[index].subs]..remove(name), styles: {...list[index].styles}..remove(name));
    await _moveAway(kind, (category, sub) => category == parent && sub == name, (parent, ''));
    await _saveCategories();
  });

  Future<void> _moveAway(TxnKind kind, bool Function(String category, String sub) gone, (String, String) to, {bool dropEmpty = false}) async {
    if (kind == TxnKind.expense) {
      for (final b in _budgets.values.toList()) {
        final rest = {
          for (final entry in b.categories)
            if (!gone(entry.split('/').first, entry.contains('/') ? entry.split('/').last : '')) entry
        };
        if (rest.length == b.categories.length) continue;
        rest.isEmpty && dropEmpty ? await deleteBudget(b.id) : await saveBudget(b.withCategories(rest.isEmpty ? {to.$1} : rest));
      }
    }
    await _recategorize(kind, (category, sub) => gone(category, sub) ? to : (category, sub), budgets: false);
  }

  Future<void> saveTxn(Txn t) {
    _txns[t.id] = t;
    return _put('txn', t.id, t.toJson());
  }

  Future<void> deleteTxn(String id) => _atomically(() async {
    _txns.remove(id);
    await _remove('txn', id);
    if (id.split('|') case ['bill', final billId, final day]) {
      final b = _bills[billId], due = DateTime.parse(day);
      if (b == null) return;
      final latest = b.everyMonths == 0 ? b.paidOn != null && dateOnly(b.due) == due : dateOnly(b.due) == dayInMonth(due.year, due.month + b.everyMonths, b.anchorDay);
      if (latest) await saveBill(_billAt(b, due));
    }
  });

  Bill _billAt(Bill b, DateTime due, {DateTime? paidOn}) =>
      Bill(id: b.id, name: b.name, amount: b.amount, due: due, everyMonths: b.everyMonths, anchorDay: b.anchorDay, accountId: b.accountId, autopay: b.autopay, subscription: b.subscription, paidOn: paidOn);

  Future<void> saveBill(Bill b) {
    _bills[b.id] = b;
    return _put('bill', b.id, b.toJson());
  }

  Future<void> deleteBill(String id) {
    _bills.remove(id);
    return _remove('bill', id);
  }

  Future<void> saveBudget(Budget b) {
    _budgets[b.id] = b;
    return _put('budget', b.id, b.toJson());
  }

  Future<void> deleteBudget(String id) {
    _budgets.remove(id);
    return _remove('budget', id);
  }

  Future<void> saveRecurring(Recurring r) {
    _recurring[r.id] = r;
    return _put('recurring', r.id, r.toJson());
  }

  Future<void> deleteRecurring(String id) {
    _recurring.remove(id);
    return _remove('recurring', id);
  }

  Future<void> addRepeating(Txn t, RepeatUnit unit) => _atomically(() async {
    final r = Recurring(kind: t.kind, amount: t.amount, accountId: t.accountId, toAccountId: t.toAccountId, category: t.category, sub: t.sub, note: t.note, start: dateOnly(t.date), unit: unit, autoConfirm: true, done: 1);
    await saveRecurring(r);
    await saveTxn(t);
    await runRecurring();
  });

  Future<void> confirmRecurring(Recurring r, {DateTime? now}) => _atomically(() async {
    final due = r.next;
    if (due == null) return;
    final today = now ?? DateTime.now();
    final id = 'rec|${r.id}|${due.toIso8601String().substring(0, 10)}';
    if (!_txns.containsKey(id)) {
      await saveTxn(_matched(
          Txn(id: id, kind: r.kind, amount: r.amount, date: due.isAfter(today) ? today : DateTime(due.year, due.month, due.day, 9), accountId: r.accountId, toAccountId: r.toAccountId, category: r.category, sub: r.sub, note: r.note, salary: r.kind == TxnKind.income && r.category == 'Salary'),
          expenseCategories,
          incomeCategories));
    }
    await saveRecurring(r.advanced());
  });

  Future<void> runRecurring([DateTime? now]) async {
    final today = now ?? DateTime.now();
    bool due(Recurring r) => r.autoConfirm && r.next != null && !r.next!.isAfter(today);
    if (!_recurring.values.any(due)) return;
    await _atomically(() async {
      for (final id in [..._recurring.keys]) {
        while (due(_recurring[id]!)) {
          await confirmRecurring(_recurring[id]!, now: today);
        }
      }
    });
  }

  Future<void> payBill(Bill b, {DateTime? on, int? amount}) => _atomically(() async {
    final date = on ?? DateTime.now();
    final key = 'bill|${b.id}|${b.due.toIso8601String().substring(0, 10)}';
    await saveTxn(Txn(id: _txns.containsKey(key) ? newId() : key, kind: TxnKind.expense, amount: amount ?? b.amount, date: date, accountId: b.accountId, category: expenseCategories.any((c) => c.name == 'Bills') ? 'Bills' : 'Other', note: b.name));
    await saveBill(b.everyMonths == 0 ? _billAt(b, b.due, paidOn: date) : _billAt(b, nextDue(b)));
  });

  Future<void> saveHome({List<String>? order, Set<String>? hidden, Set<String>? accounts}) {
    homeOrder = order ?? homeOrder;
    homeHidden = hidden ?? homeHidden;
    balanceAccounts = accounts ?? balanceAccounts;
    return _put('setting', 'home', {'order': homeOrder, 'hidden': homeHidden.toList(), 'accounts': balanceAccounts.toList()});
  }

  Future<void> saveSkin(String name) {
    skin = name;
    return _put('setting', 'skin', {'skin': name});
  }

  Future<void> markBackup(DateTime at) {
    lastBackup = at;
    return _put('setting', 'backup', {'at': at.toIso8601String()});
  }

  Future<void> markWelcomed() {
    welcomed = true;
    return _put('setting', 'welcomed', {});
  }

  Future<void> saveSearches(List<String> words) {
    searches = words;
    return _put('setting', 'searches', {'words': words});
  }

  Future<void> saveWidgetBudgets(List<String> ids) {
    widgetBudgets = ids;
    return _put('setting', 'widget', {'budgets': ids});
  }

  List<Category> _merged(List<Category> from, List<Category> mine) => [
        for (final c in from)
          if (mine.where((m) => m.name == c.name).firstOrNull case final old?)
            c.copyWith(subs: {...c.subs, ...old.subs}.toList(), styles: {...old.styles, ...c.styles})
          else
            c,
        ...mine.where((m) => !from.any((c) => c.name == m.name)),
      ];

  bool _untouched(Budget b) => defaultBudgets().any((d) => d.id == b.id && jsonEncode(d.toJson()) == jsonEncode(b.toJson()));

  Future<int> importKosh(KoshData data) async {
    var added = 0;
    await _atomically(() async {
      final ids = <String, String>{};
      final taken = <String>{};
      for (final a in data.accounts) {
        final same = _accounts[a.id];
        final old = same ?? _accounts.values.where((x) => !taken.contains(x.id) && x.name.toLowerCase() == a.name.toLowerCase()).firstOrNull;
        final id = ids[a.id] = old?.id ?? a.id;
        taken.add(id);
        if (old == null) {
          await saveAccount(a);
        } else if (same == null && !_accountUsed(id)) {
          await saveAccount(Account(id: id, name: a.name, type: a.type, opening: a.opening, limit: old.limit, statementDay: old.statementDay, dueDay: old.dueDay, last4: a.last4, shortName: old.shortName, icon: a.icon, color: a.color, paidStatement: old.paidStatement, dueAmount: old.dueAmount, dueFor: old.dueFor));
        } else if (same == null && old.opening == 0) {
          await saveAccount(Account(id: id, name: old.name, type: old.type, opening: a.opening, limit: old.limit, statementDay: old.statementDay, dueDay: old.dueDay, last4: old.last4, shortName: old.shortName, icon: old.icon, color: old.color, paidStatement: old.paidStatement, dueAmount: old.dueAmount, dueFor: old.dueFor));
        }
      }
      String key(Txn t, String from) => '${t.kind.name}|${t.amount}|${t.date.millisecondsSinceEpoch ~/ 1000}|$from';
      final incoming = {for (final t in data.txns) t.id};
      final have = <String, int>{};
      for (final t in _txns.values.where((t) => !incoming.contains(t.id))) {
        final k = key(t, t.accountId);
        have[k] = (have[k] ?? 0) + 1;
      }
      final fresh = <Txn>[];
      for (final t in data.txns) {
        if (_txns.containsKey(t.id)) continue;
        final from = ids[t.accountId]!, k = key(t, from);
        if ((have[k] ?? 0) > 0) {
          have[k] = have[k]! - 1;
          continue;
        }
        fresh.add(Txn(id: t.id, kind: t.kind, amount: t.amount, date: t.date, accountId: from, toAccountId: ids[t.toAccountId], category: t.category, sub: t.sub, note: t.note, salary: t.salary));
      }
      expenseCategories = _merged(data.expense, expenseCategories);
      incomeCategories = _merged(data.income, incomeCategories);
      added = await importAll(const [], fresh);
      await _saveCategories();
      final mine = [..._budgets.values];
      for (final b in data.budgets) {
        final held = mine.where((x) => x.id == b.id).firstOrNull;
        final same = mine.where((x) => x.name == b.name).toList();
        final stock = defaultBudgets().where((d) => d.id == b.id).firstOrNull;
        final edited = held != null && !_untouched(held);
        final clash = edited && stock != null && held.name == stock.name && b.name != stock.name;
        if ((edited && !clash) || same.any((x) => !_untouched(x))) continue;
        for (final x in same.where((x) => x.id != b.id)) {
          await deleteBudget(x.id);
        }
        await saveBudget(Budget(id: clash ? newId() : b.id, name: b.name, limit: b.limit, icon: b.icon, color: b.color, period: b.period, every: b.every, start: b.start, end: b.end, accounts: {for (final a in b.accounts) ?ids[a]}, categories: b.categories));
      }
    });
    return added;
  }

  String exportBackup() => jsonEncode({
        'format': 'hisab-backup',
        'version': 1,
        'accounts': [for (final a in _accounts.values) a.toJson()],
        'txns': [for (final t in _txns.values) t.toJson()],
        'bills': [for (final b in _bills.values) b.toJson()],
        'budgets': [for (final b in _budgets.values) b.toJson()],
        'recurring': [for (final r in _recurring.values) r.toJson()],
        'categories': {'expense': [for (final c in expenseCategories) c.toJson()], 'income': [for (final c in incomeCategories) c.toJson()]},
        'home': {'order': homeOrder, 'hidden': [...homeHidden], 'accounts': [...balanceAccounts]},
        'theme': themeMode.name,
        'skin': skin,
        'accountOrder': accountOrder,
        'widgetBudgets': widgetBudgets,
        'budgetOrder': budgetOrder,
      });

  (List<Category>, List<String>) _gaps(String kind, List<Category> mine, List<Category> file) {
    final out = [...mine], notes = <String>[];
    for (final c in file) {
      final i = out.indexWhere((m) => m.name.toLowerCase() == c.name.toLowerCase());
      if (i < 0) {
        out.add(c);
        notes.add('$kind category: ${c.name}');
        continue;
      }
      final add = [for (final x in c.subs) if (!out[i].subs.any((m) => m.toLowerCase() == x.toLowerCase())) x];
      if (add.isEmpty) continue;
      out[i] = out[i].copyWith(subs: [...out[i].subs, ...add], styles: {...c.styles, ...out[i].styles});
      notes.addAll([for (final x in add) '$kind sub-category: ${out[i].name} / $x']);
    }
    return (out, notes);
  }

  Account? _named(String name) => _accounts.values.where((a) => a.name.toLowerCase() == name.toLowerCase()).firstOrNull;

  BackupPlan planBackup(String source) {
    try {
      final j = jsonDecode(source) as Map<String, Object?>;
      if (j['format'] != 'hisab-backup' || j['version'] != 1) throw const FormatException('This backup is from a different app or version');
      List<T> read<T>(Object? list, T Function(Map<String, Object?>) parse) => [for (final e in list as List) parse(e as Map<String, Object?>)];
      final accounts = read(j['accounts'], Account.fromJson);
      final categories = j['categories'] as Map<String, Object?>;
      final expense = read(categories['expense'], Category.fromJson), income = read(categories['income'], Category.fromJson);
      final missing = [
        for (final a in accounts) if (_named(a.name) == null) '${a.type == AccountType.card ? 'Card' : 'Account'}: ${a.label}',
        ..._gaps('Expense', expenseCategories, expense).$2,
        ..._gaps('Income', incomeCategories, income).$2,
      ];
      return BackupPlan(accounts, read(j['txns'], Txn.fromJson), expense, income, missing);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('This backup is damaged');
    }
  }

  Future<int> mergeBackup(BackupPlan plan) async {
    var added = 0;
    await _atomically(() async {
      final ids = <String, String>{};
      for (final a in plan.accounts) {
        final mine = _named(a.name);
        if (mine != null) {
          ids[a.id] = mine.id;
          continue;
        }
        final id = ids[a.id] = _accounts.containsKey(a.id) ? newId() : a.id;
        await saveAccount(Account.fromJson({...a.toJson(), 'id': id}));
      }
      expenseCategories = _gaps('Expense', expenseCategories, plan.expense).$1;
      incomeCategories = _gaps('Income', incomeCategories, plan.income).$1;
      await _saveCategories();
      added = await importAll(const [], [
        for (final t in plan.txns)
          if (ids[t.accountId] case final from?)
            Txn(id: t.id, kind: t.kind, amount: t.amount, date: t.date, accountId: from, toAccountId: ids[t.toAccountId], category: t.category, sub: t.sub, note: t.note, salary: t.salary),
      ]);
    });
    return added;
  }

  Future<int> importBackup(String source) async {
    final List<Account> accounts;
    final List<Txn> txns;
    final List<Bill> bills;
    final List<Budget> budgets;
    final List<Recurring> recurring;
    final List<Category> expense, income;
    final List<String> order, hidden, shown, arranged, widgeted, ranked;
    final ThemeMode theme;
    final String? look;
    try {
      final j = jsonDecode(source) as Map<String, Object?>;
      if (j['format'] != 'hisab-backup' || j['version'] != 1) throw const FormatException('This backup is from a different app or version');
      List<T> read<T>(Object? list, T Function(Map<String, Object?>) parse) => [for (final e in list as List) parse(e as Map<String, Object?>)];
      accounts = read(j['accounts'], Account.fromJson);
      txns = read(j['txns'], Txn.fromJson);
      bills = read(j['bills'], Bill.fromJson);
      budgets = read(j['budgets'], Budget.fromJson);
      recurring = read(j['recurring'] ?? const [], Recurring.fromJson);
      final categories = j['categories'] as Map<String, Object?>;
      expense = read(categories['expense'], Category.fromJson);
      income = read(categories['income'], Category.fromJson);
      final home = j['home'] as Map<String, Object?>;
      order = (home['order'] as List).cast<String>().toList();
      hidden = (home['hidden'] as List).cast<String>().toList();
      shown = (home['accounts'] as List).cast<String>().toList();
      theme = ThemeMode.values.byName(j['theme'] as String);
      look = j['skin'] as String?;
      arranged = ((j['accountOrder'] as List?) ?? const []).cast<String>().toList();
      widgeted = ((j['widgetBudgets'] as List?) ?? const []).cast<String>().toList();
      ranked = ((j['budgetOrder'] as List?) ?? const []).cast<String>().toList();
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('This backup is damaged');
    }
    final added = txns.where((t) => !_txns.containsKey(t.id)).length;
    final ids = {for (final a in accounts) a.id}, names = {for (final a in accounts) a.name};
    final kept = {for (final b in budgets) b.id};
    List<Category> own(List<Category> mine, List<Category> stock) =>
        [for (final c in mine) if (!stock.any((d) => jsonEncode(d.toJson()) == jsonEncode(c.toJson()))) c];
    await _atomically(() async {
      for (final b in _budgets.values.where((b) => !kept.contains(b.id) && _untouched(b)).toList()) {
        await deleteBudget(b.id);
      }
      String same(Txn t, String? from, String? to) => '${t.kind.name}|${t.amount}|${t.date.millisecondsSinceEpoch}|${from?.toLowerCase()}|${to?.toLowerCase()}';
      final named = {for (final a in accounts) a.id: a.name}, incoming = {for (final t in txns) t.id};
      final coming = <String, int>{};
      for (final t in txns) {
        final k = same(t, named[t.accountId], named[t.toAccountId]);
        coming[k] = (coming[k] ?? 0) + 1;
      }
      for (final t in _txns.values.where((t) => t.id.startsWith('tw|') && !incoming.contains(t.id)).toList()) {
        final k = same(t, _accounts[t.accountId]?.name, _accounts[t.toAccountId]?.name);
        if ((coming[k] ?? 0) == 0) continue;
        coming[k] = coming[k]! - 1;
        await deleteTxn(t.id);
      }
      for (final a in _accounts.values.where((a) => !ids.contains(a.id) && names.contains(a.name) && !_accountUsed(a.id)).toList()) {
        _accounts.remove(a.id);
        await _remove('account', a.id);
      }
      for (final a in accounts) {
        await saveAccount(a);
      }
      for (final t in txns) {
        await saveTxn(_matched(t, expense, income));
      }
      for (final b in bills) {
        await saveBill(b);
      }
      for (final b in budgets) {
        await saveBudget(b);
      }
      for (final r in recurring) {
        await saveRecurring(r);
      }
      expenseCategories = _merged(expense, own(expenseCategories, defaultExpenseCategories));
      incomeCategories = _merged(income, own(incomeCategories, defaultIncomeCategories));
      _addCategoriesOf(_txns.values, expenseCategories, incomeCategories);
      await _saveCategories();
      await runRecurring();
      if (widgeted.isNotEmpty) await saveWidgetBudgets(widgeted);
      await saveHome(order: order, hidden: hidden.toSet(), accounts: shown.toSet().intersection(_accounts.keys.toSet()));
      await setTheme(theme);
      if (look != null) await saveSkin(look);
      if (arranged.isNotEmpty) await _saveAccountOrder(arranged);
      if (ranked.isNotEmpty) await _saveBudgetOrder(ranked);
    });
    return added;
  }

  Future<void> setTheme(ThemeMode mode) {
    themeMode = mode;
    return _put('setting', 'theme', {'theme': mode.name});
  }
}
