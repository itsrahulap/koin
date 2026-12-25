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

String writeCsv(Iterable<Account> accounts, List<Txn> newestFirst) {
  final names = {for (final a in accounts) a.id: a.name};
  final out = StringBuffer('Date,Transaction,Account,Currency,Amount,Amount_INR,Category,Subcategory,Note\n');
  String quote(String v) => '"${(RegExp(r'^[=+@]').hasMatch(v) ? "'$v" : v).replaceAll('"', '""')}"';
  void row(DateTime date, String type, String account, int paise, [String category = '', String sub = '', String note = '']) {
    final amount = (paise / 100).toStringAsFixed(2);
    out.writeln([date.toIso8601String(), type, account, 'INR', amount, amount].map((v) => '"${v.replaceAll('"', '""')}"').followedBy([category, sub, note].map(quote)).join(','));
  }

  final first = newestFirst.isEmpty ? DateTime.now() : newestFirst.last.date;
  for (final a in accounts) {
    row(first, 'Opening', a.name, a.opening);
  }
  for (final t in newestFirst.reversed) {
    final from = names[t.accountId];
    if (from == null) continue;
    if (t.kind == TxnKind.transfer) {
      final to = names[t.toAccountId];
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

  final byName = {for (final a in existing) a.name.toLowerCase(): a};
  final used = <String, Account>{};
  Account account(String name) {
    final key = name.toLowerCase();
    final type = key.contains('card') ? AccountType.card : (key.contains('cash') ? AccountType.cash : AccountType.bank);
    return used[key] ??= byName[key] ?? Account(name: name, type: type);
  }

  final txns = <Txn>[];
  final openings = <String, int>{};
  final seen = <String, int>{};
  String id(String key) => 'tw|$key|${seen[key] = (seen[key] ?? 0) + 1}';
  final out = <String, List<String>>{}, into = <String, List<String>>{};

  for (var line = 1; line < rows.length; line++) {
    final row = rows[line];
    String at(String column) => header.indexOf(column) < row.length ? row[header.indexOf(column)] : '';
    final date = DateTime.tryParse(at('Date'));
    final value = double.tryParse(at('Amount_INR'));
    if (date == null || value == null || !value.isFinite || at('Account').isEmpty) throw FormatException('Line ${line + 1} could not be read');
    final paise = (value.abs() * 100).round();
    final type = at('Transaction');

    if (type == 'Opening') {
      openings[account(at('Account')).id] = (value * 100).round();
    } else if (type == 'Transfer') {
      final key = '${at('Date')}|$paise';
      (value < 0 ? out : into).putIfAbsent(key, () => []).add(at('Account'));
    } else if (type == 'Income' || type == 'Expense') {
      final kind = type == 'Income' ? TxnKind.income : TxnKind.expense;
      final from = account(at('Account'));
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
      final from = account(out[key]![i]), to = account(into[key]![i]);
      txns.add(Txn(
          id: id('$date|Transfer|${from.name}|${to.name}|$paise'),
          kind: TxnKind.transfer,
          amount: int.parse(paise),
          date: DateTime.parse(date),
          accountId: from.id,
          toAccountId: to.id));
    }
  }
  return (accounts: used.values.toList(), txns: txns, openings: openings);
}
