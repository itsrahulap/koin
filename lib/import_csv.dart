import 'models.dart';

List<List<String>> parseCsv(String source) {
  final text = source.startsWith('\uFEFF') ? source.substring(1) : source;
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  void endCell() {
    row.add(cell.toString());
    cell.clear();
  }

  void endRow() {
    endCell();
    if (row.length > 1 || row.first.isNotEmpty) rows.add(row);
    row = [];
  }

  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < text.length && text[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      endCell();
    } else if (c == '\n') {
      endRow();
    } else if (c != '\r') {
      cell.write(c);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}

String _plain(String cell) => RegExp(r"^'[=+@]").hasMatch(cell) ? cell.substring(1) : cell;

const _largest = 999999999.99;

DateTime? _readDate(String raw) {
  final parsed = DateTime.tryParse(raw);
  final parts = RegExp(r'^(\d{4})-?(\d\d)-?(\d\d)').firstMatch(raw);
  if (parsed == null || parts == null) return null;
  final month = int.parse(parts[2]!), day = int.parse(parts[3]!);
  final real = DateTime.utc(int.parse(parts[1]!), month, day);
  return real.month == month && real.day == day ? parsed : null;
}

String writeCsv(Iterable<Account> accounts, List<Txn> newestFirst) {
  final byId = {for (final a in accounts) a.id: a};
  final out = StringBuffer('Date,Transaction,Account,Currency,Amount,Amount_INR,Category,Subcategory,Note,Account_Type,Limit,Bill_Day,Due_Day,Last4,Due_Amount,Due_For\n');
  String bare(String v) => '"${v.replaceAll('"', '""')}"';
  String quote(String v) => bare(RegExp(r'^[=+@]').hasMatch(v) ? "'$v" : v);
  String decimal(int paise) => (paise / 100).toStringAsFixed(2);
  void row(DateTime date, String type, Account a, int paise, [String category = '', String sub = '', String note = '']) {
    final card = type == 'Opening' && a.type == AccountType.card;
    out.writeln([
      ...[date.toIso8601String(), type, a.name, 'INR', decimal(paise), decimal(paise)].map(bare),
      ...[category, sub, note].map(quote),
      ...[a.type.name, card ? decimal(a.limit) : '', card ? '${a.statementDay}' : '', card ? '${a.dueDay}' : '', type == 'Opening' ? a.last4 : '', card && a.dueAmount != null ? decimal(a.dueAmount!) : '', card ? a.dueFor?.toIso8601String() ?? '' : ''].map(bare),
    ].join(','));
  }

  final first = newestFirst.isEmpty ? DateTime.now() : newestFirst.last.date;
  for (final a in accounts) {
    row(first, 'Opening', a, a.opening);
  }
  for (final t in newestFirst.reversed) {
    final from = byId[t.accountId];
    if (from == null) continue;
    if (t.kind == TxnKind.transfer) {
      final to = byId[t.toAccountId];
      if (to == null) continue;
      row(t.date, 'Transfer', from, -t.amount, '', '', t.note);
      row(t.date, 'Transfer', to, t.amount, '', '', t.note);
    } else {
      final income = t.kind == TxnKind.income;
      row(t.date, income ? 'Income' : 'Expense', from, income ? t.amount : -t.amount, t.category, t.sub, t.note);
    }
  }
  return out.toString();
}

({List<Account> accounts, List<Txn> txns, Map<String, int> openings}) readTrackWallet(String source, Iterable<Account> existing) {
  final rows = parseCsv(source);
  const columns = ['Date', 'Transaction', 'Account', 'Amount_INR', 'Category', 'Subcategory', 'Note'];
  final header = rows.isEmpty ? <String>[] : rows.first;
  if (columns.any((c) => !header.contains(c))) throw const FormatException('This CSV file is not in a supported format');

  final used = <String, Account>{};
  Account account(String Function(String) at) {
    final name = at('Account'), key = name.toLowerCase();
    final given = AccountType.values.asNameMap()[at('Account_Type')];
    final guess = given ?? (key.contains('card') ? AccountType.card : (key.contains('cash') ? AccountType.cash : AccountType.bank));
    return used['$key|${guess.name}'] ??= () {
      final named = existing.where((a) => a.name.toLowerCase() == key);
      final limit = double.tryParse(at('Limit')) ?? 0;
      final owed = double.tryParse(at('Due_Amount'));
      return named.where((a) => a.type == guess).firstOrNull ??
          (given == null ? named.firstOrNull : null) ??
          Account(
              name: name,
              type: guess,
              limit: limit > 0 && limit <= _largest ? (limit * 100).round() : 0,
              statementDay: (int.tryParse(at('Bill_Day')) ?? 1).clamp(1, 31),
              dueDay: (int.tryParse(at('Due_Day')) ?? 1).clamp(1, 31),
              last4: at('Last4'),
              dueAmount: owed != null && owed.abs() <= _largest ? (owed * 100).round() : null,
              dueFor: _readDate(at('Due_For')));
    }();
  }

  final txns = <Txn>[];
  final openings = <String, int>{};
  final seen = <String, int>{};
  String id(String key) => 'tw|$key|${seen[key] = (seen[key] ?? 0) + 1}';
  final out = <String, List<(Account, String)>>{}, into = <String, List<Account>>{};

  for (var line = 1; line < rows.length; line++) {
    final row = rows[line];
    String at(String column) {
      final i = header.indexOf(column);
      return i >= 0 && i < row.length ? row[i] : '';
    }

    final date = _readDate(at('Date'));
    final value = double.tryParse(at('Amount_INR'));
    if (date == null) throw FormatException('Line ${line + 1}: Date "${at('Date')}" is not like 2026-12-25');
    if (value == null || !value.isFinite) throw FormatException('Line ${line + 1}: Amount_INR "${at('Amount_INR')}" is not a plain number like 1200.50');
    if (at('Account').isEmpty) throw FormatException('Line ${line + 1}: Account is empty');
    if (value.abs() > _largest) throw FormatException('Line ${line + 1}: the amount is too large');
    final paise = (value.abs() * 100).round();
    final type = at('Transaction');

    if (type == 'Opening') {
      openings[account(at).id] = (value * 100).round();
    } else if (paise == 0) {
      continue;
    } else if (type == 'Transfer') {
      final key = '${at('Date')}|$paise';
      if (value < 0) {
        out.putIfAbsent(key, () => []).add((account(at), _plain(at('Note'))));
      } else {
        into.putIfAbsent(key, () => []).add(account(at));
      }
    } else if (type == 'Income' || type == 'Expense') {
      final kind = type == 'Income' ? TxnKind.income : TxnKind.expense;
      final from = account(at);
      final category = at('Category').isEmpty ? 'Other' : _plain(at('Category'));
      txns.add(Txn(
          id: id('${at('Date')}|$type|${from.name}|$paise'),
          kind: kind,
          amount: paise,
          date: date,
          accountId: from.id,
          category: category,
          sub: _plain(at('Subcategory')),
          note: _plain(at('Note')),
          salary: kind == TxnKind.income && category == 'Salary'));
    } else {
      throw FormatException('Line ${line + 1}: unknown type "$type"');
    }
  }

  if (out.length != into.length || out.keys.any((k) => out[k]!.length != into[k]?.length)) {
    throw const FormatException('A transfer is missing one of its two rows');
  }
  for (final key in out.keys) {
    final [date, paise] = key.split('|');
    for (var i = 0; i < out[key]!.length; i++) {
      final (from, note) = out[key]![i];
      final to = into[key]![i];
      txns.add(Txn(
          id: id('$date|Transfer|${from.name}|${to.name}|$paise'),
          kind: TxnKind.transfer,
          amount: int.parse(paise),
          date: DateTime.parse(date),
          accountId: from.id,
          toAccountId: to.id,
          note: note));
    }
  }
  return (accounts: used.values.toList(), txns: txns, openings: openings);
}
