import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ledger.dart';
import 'models.dart';
import 'period.dart';
import 'store.dart';

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child}) : super(notifier: store);
  static Store of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

class Skin {
  const Skin(this.label, {required this.hero, required this.a, required this.b, required this.c, required this.d, required this.btn, this.onHero = Colors.white, this.heroMute = const Color(0xFFB0BCC8), this.sheet = Colors.white, this.soft = const Color(0xFFF4F5F8), this.ink = const Color(0xFF111418), this.mute = const Color(0xFF5F6570), this.line = const Color(0xFFE6E7EC), this.onBtn = Colors.white, this.bad = const Color(0xFFC2413B), this.good = const Color(0xFF23804A), this.warn = const Color(0xFFA86412), this.dark = false});
  final String label;
  final Color hero, onHero, heroMute, sheet, soft, ink, mute, line, a, b, c, d, btn, onBtn, bad, good, warn;
  final bool dark;
  List<Color> get tints => [a, b, c, d];
}

const onTint = Color(0xFF111418);

Color tabAccent(BuildContext context) => context.store.look == 'mint' ? context.skin.a : context.skin.b;

const skins = {
  'pine': Skin('Pine', hero: Color(0xFF24424D), heroMute: Color(0xFFA9BFC6), a: Color(0xFFCFC3F2), b: Color(0xFFCDF267), c: Color(0xFF82D08B), d: Color(0xFFF8EFE7), btn: Color(0xFF24424D)),
  'mint': Skin('Mint', hero: Color(0xFFBFD9CB), onHero: Color(0xFF171A18), heroMute: Color(0xFF45554D), sheet: Color(0xFFF7F6EF), soft: Colors.white, line: Color(0xFFE4E2D6), a: Color(0xFFE8DC84), b: Color(0xFFB5D3C4), c: Color(0xFFDAD5BC), d: Color(0xFFEEECDD), btn: Color(0xFF1F1F1F)),
  'mono': Skin('Mono', hero: Color(0xFF0B0B0C), heroMute: Color(0xFF9A9AA0), soft: Color(0xFFF6F4F1), a: Color(0xFFE3DDEE), b: Color(0xFFC9E1DC), c: Color(0xFFEFEBE5), d: Color(0xFFF3E4D7), btn: Color(0xFF0B0B0C)),
  'sky': Skin('Sky', hero: Color(0xFFB9CBE6), onHero: Color(0xFF1B2438), heroMute: Color(0xFF3F4D70), sheet: Color(0xFFEDF1FA), soft: Color(0xFFF8FAFF), line: Color(0xFFD9E0F0), a: Color(0xFFC8D6F0), b: Color(0xFF8FE3B4), c: Color(0xFFD5EFE6), d: Color(0xFFE4E9F7), btn: Color(0xFF26345C)),
  'midnight': Skin('Midnight', hero: Color(0xFF0E1430), heroMute: Color(0xFF9AA3C7), a: Color(0xFF6FD9E4), b: Color(0xFFA6F06A), c: Color(0xFFF4A09A), d: Color(0xFFC9D4FF), btn: Color(0xFF14307A)),
  'dark': Skin('Dark', hero: Color(0xFF1B1E29), heroMute: Color(0xFF9298AD), sheet: Color(0xFF0F1117), soft: Color(0xFF1A1E28), ink: Color(0xFFF1F3F9), mute: Color(0xFF9298AD), line: Color(0xFF2A2F3D), a: Color(0xFFC9BEF5), b: Color(0xFFC6EF6B), c: Color(0xFF86D8C0), d: Color(0xFFF1D3B8), btn: Color(0xFF5B52E0), bad: Color(0xFFFF7A7F), good: Color(0xFF34D399), warn: Color(0xFFFBBF24), dark: true),
};

extension SkinContext on BuildContext {
  Store get store => StoreScope.of(this);
  Skin get skin => skins[StoreScope.of(this).look] ?? skins.values.first;
}

const logoColors = {
  'pine': [Color(0xFF24424D), Color(0xFFCDF267), Color(0xFFCFC3F2), Color(0xFF82D08B)],
  'mint': [Color(0xFFBFD9CB), Color(0xFF1F1F1F), Color(0xFFFFFFFF), Color(0xFFE8DC84)],
  'mono': [Color(0xFF0B0B0C), Color(0xFFC9E1DC), Color(0xFFE3DDEE), Color(0xFFF3E4D7)],
  'sky': [Color(0xFFB9CBE6), Color(0xFF26345C), Color(0xFFFFFFFF), Color(0xFF8FE3B4)],
  'midnight': [Color(0xFF0E1430), Color(0xFFA6F06A), Color(0xFF6FD9E4), Color(0xFFF4A09A)],
  'dark': [Color(0xFF1B1E29), Color(0xFFC6EF6B), Color(0xFFC9BEF5), Color(0xFF7C74FF)],
};

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 56, this.skin});
  final double size;
  final String? skin;
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Koin',
        image: true,
        child: CustomPaint(size: Size.square(size), painter: _LogoPainter(logoColors[skin ?? context.store.look] ?? logoColors.values.first)),
      );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.colors);
  final List<Color> colors;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 72);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 72, 72), const Radius.circular(20)), Paint()..color = colors[0]);
    final gap = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = colors[0];
    for (final (y, color) in [(48.0, colors[3]), (37.0, colors[2]), (26.0, colors[1])]) {
      final coin = Rect.fromCenter(center: Offset(36, y), width: 39.5, height: 15.5);
      canvas.drawOval(coin, Paint()..color = color);
      canvas.drawOval(coin, gap);
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.colors != colors;
}

ThemeData themeOf(Skin s) {
  final scheme = ColorScheme.fromSeed(seedColor: s.btn, brightness: s.dark ? Brightness.dark : Brightness.light).copyWith(primary: s.dark ? const Color(0xFFA9A3FF) : (s.onHero == Colors.white ? s.btn : s.ink), onPrimary: s.onBtn, surface: s.sheet, onSurface: s.ink, error: s.bad);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: s.sheet,
    splashFactory: NoSplash.splashFactory,
    tooltipTheme: const TooltipThemeData(preferBelow: false),
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: s.soft, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
  );
}

String grouped(String digits) => digits.replaceAll(RegExp(r'\B(?=(\d\d)*\d{3}$)'), ',');

String money(int paise) {
  final abs = paise.abs();
  final whole = grouped('${abs ~/ 100}');
  final fraction = abs % 100 == 0 ? '' : '.${(abs % 100).toString().padLeft(2, '0')}';
  return '${paise < 0 ? '- ' : ''}₹$whole$fraction';
}

final moneyInput = [
  TextInputFormatter.withFunction((before, after) => RegExp(r'^-?\d{0,9}(\.\d{0,2})?$').hasMatch(after.text) || after.text.length < before.text.length ? after : before),
];

int? parseMoney(String text) {
  final value = double.tryParse(text.replaceAll(RegExp(r'[\s,₹]'), ''));
  return value == null || !value.isFinite ? null : (value * 100).round();
}

String plain(int paise) => paise % 100 == 0 ? '${paise ~/ 100}' : (paise / 100).toStringAsFixed(2);

bool shortScreen(BuildContext context) => MediaQuery.sizeOf(context).height < 500;

String? shortfall(Account a, int before, int amount) {
  final after = before - amount;
  if (isCard(a)) return a.limit > 0 && -after > a.limit ? '${a.label} will be ${money(-after - a.limit)} over its limit.' : null;
  return before >= 0 && after < 0 ? '${a.label} will drop to ${money(after)}.' : null;
}

String shortDate(DateTime d) => '${d.day} ${monthNames[d.month - 1].substring(0, 3)}';

bool isCard(Account a) => a.type == AccountType.card;

const sources = [AccountType.bank, AccountType.cash, AccountType.card];

String sourceName(AccountType type) => switch (type) { AccountType.bank => 'Bank', AccountType.cash => 'Cash', AccountType.card => 'Credit card' };

IconData sourceIcon(AccountType type) => switch (type) { AccountType.bank => Icons.account_balance_rounded, AccountType.cash => Icons.payments_rounded, AccountType.card => Icons.credit_card_rounded };

List<Account> group(Store store, AccountType type) => store.accountsOf(type);

double tall(BuildContext context, double height) => math.max(height, math.min(MediaQuery.textScalerOf(context).scale(height), height * 1.7));

int groupTotal(Store store, AccountType type) => group(store, type).fold(0, (s, a) => s + balanceNow(a, store.txns));

AccountType lastSource(Store store) {
  for (final t in store.txns) {
    if (t.kind != TxnKind.expense) continue;
    final account = store.account(t.accountId);
    if (account != null) return account.type;
  }
  return sources.firstWhere((type) => group(store, type).isNotEmpty, orElse: () => AccountType.bank);
}

List<Txn> spendsIn(Store store, DateTime from, DateTime to) => between(store.txns, from, to).where((t) => t.kind == TxnKind.expense).toList();

Category categoryNamed(String name, TxnKind kind) {
  final list = kind == TxnKind.income ? incomeCategories : expenseCategories;
  return list.where((c) => c.name == name).firstOrNull ?? Category(name, 5, 5);
}

Color tintOf(Skin s, String name) {
  final i = expenseCategories.indexWhere((c) => c.name == name);
  return s.tints[(i < 0 ? name.length : i) % 4];
}

Future<void> push(BuildContext context, Widget screen) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

void toast(BuildContext context, String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

Future<bool> guard(BuildContext context, Future<void> Function() work) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await work();
    return true;
  } catch (_) {
    messenger.showSnackBar(const SnackBar(content: Text('Could not save. Try again.')));
    return false;
  }
}

Future<bool> confirm(BuildContext context, String title, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(title: Text(title), actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
      ]),
    ) ??
    false;

class Grow extends StatelessWidget {
  const Grow(this.builder, {super.key});
  final Widget Function(double t) builder;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, t, _) => builder(t),
      );
}

Duration motion(BuildContext context, int ms) => MediaQuery.disableAnimationsOf(context) ? Duration.zero : Duration(milliseconds: ms);

class Rise extends StatefulWidget {
  const Rise(this.index, this.child, {super.key});
  final int index;
  final Widget child;
  @override
  State<Rise> createState() => _RiseState();
}

class _RiseState extends State<Rise> with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final _controller = AnimationController(vsync: this);
  late final _curve = CurvedAnimation(parent: _controller, curve: Interval(widget.index * 55 / (380 + widget.index * 55), 1, curve: Curves.easeOutCubic));
  var _started = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _controller.duration = motion(context, 380 + widget.index * 55);
    _controller.forward();
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FadeTransition(
      opacity: _curve,
      child: AnimatedBuilder(animation: _curve, builder: (_, child) => Transform.translate(offset: Offset(0, 24 * (1 - _curve.value)), child: child), child: widget.child),
    );
  }
}

List<Widget> risen(List<Widget> children) => [for (final (i, child) in children.indexed) if (i < 12) Rise(math.min(i, 8), child) else child];

class Amount extends StatelessWidget {
  const Amount(this.value, {super.key, this.style, this.compact = false});
  final int value;
  final TextStyle? style;
  final bool compact;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()),
        duration: motion(context, 700),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => Text(
            compact && value.abs() >= 1000000000 ? '${value < 0 ? '- ' : ''}₹${(v.abs() / 1000000000).toStringAsFixed(2)} Cr' : money(v == value ? value : (v / 100).round() * 100),
            style: style),
      );
}

class Sheet extends StatelessWidget {
  const Sheet({super.key, this.title, this.action, this.actionIcon, this.onAction, this.onDelete, this.close = false, this.children = const [], this.bottom});
  final String? title, action;
  final IconData? actionIcon;
  final VoidCallback? onAction, onDelete;
  final bool close;
  final List<Widget> children;
  final Widget? bottom;
  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    return AnnotatedRegion(
      value: s.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                child: Row(children: [
                  if (ModalRoute.of(context)?.canPop ?? false) IconButton(tooltip: close ? 'Close' : 'Back', onPressed: () => Navigator.maybePop(context), icon: Icon(close ? Icons.close_rounded : Icons.arrow_back_rounded)) else const SizedBox(width: 16),
                  Expanded(child: Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
                  if (onDelete != null) IconButton(tooltip: 'Delete', onPressed: onDelete, icon: Icon(Icons.delete_outline_rounded, color: s.bad)),
                  if (actionIcon != null) IconButton(tooltip: action, onPressed: onAction, icon: Icon(actionIcon)),
                ]),
              ),
            Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [...risen(children), if (shortScreen(context)) ?bottom])),
            if (bottom != null && !shortScreen(context)) Rise(3, bottom!),
          ]),
        ),
      ),
    );
  }
}

class HeroPage extends StatelessWidget {
  const HeroPage({super.key, required this.header, required this.children, this.bottom});
  final List<Widget> header, children;
  final Widget? bottom;
  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    return AnnotatedRegion(
      value: s.onHero == Colors.white ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Column(children: [
          Container(height: MediaQuery.paddingOf(context).top, color: s.hero),
          Expanded(
            child: ListView(padding: EdgeInsets.zero, children: [
              ColoredBox(
                color: s.hero,
                child: Stack(children: [
                  Positioned(right: -30, top: -20, child: _ring(s.onHero, 130)),
                  Positioned(right: 40, top: -50, child: _ring(s.onHero, 100)),
                  SafeArea(
                    top: false,
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      child: DefaultTextStyle.merge(style: TextStyle(color: s.onHero), child: IconTheme(data: IconThemeData(color: s.onHero), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: header))),
                    ),
                  ),
                ]),
              ),
              ColoredBox(
                color: s.hero,
                child: Container(height: 28, decoration: BoxDecoration(color: s.sheet, borderRadius: const BorderRadius.vertical(top: Radius.circular(28)))),
              ),
              Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: risen(children))),
            ]),
          ),
          if (bottom != null) Rise(3, bottom!),
        ]),
      ),
    );
  }

  Widget _ring(Color color, double size) => Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color.withValues(alpha: 0.14), width: 3)));
}

class Heading extends StatelessWidget {
  const Heading(this.text, {super.key, this.more, this.onMore});
  final String text;
  final String? more;
  final VoidCallback? onMore;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          if (more != null)
            Semantics(
              button: onMore != null,
              label: '$more, $text',
              excludeSemantics: true,
              onTap: onMore,
              child: InkWell(onTap: onMore, child: ConstrainedBox(constraints: BoxConstraints(minHeight: onMore == null ? 0 : 44, minWidth: 44), child: Align(widthFactor: 1, heightFactor: 1, alignment: Alignment.centerRight, child: Text(more!, style: TextStyle(fontSize: 13, color: context.skin.mute))))),
            ),
        ]),
      );
}

class IconBox extends StatelessWidget {
  const IconBox(this.icon, {super.key, required this.color, this.size = 42});
  final IconData icon;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size * 0.32)),
        child: Icon(icon, size: size * 0.55, color: onTint),
      );
}

class Item extends StatelessWidget {
  const Item({super.key, required this.icon, required this.tint, required this.title, this.sub = '', this.value = '', this.note, this.color, this.onTap, this.boxed = false, this.progress, this.progressColor});
  final IconData icon;
  final Color tint;
  final String title, sub, value;
  final String? note;
  final Color? color, progressColor;
  final VoidCallback? onTap;
  final bool boxed;
  final double? progress;
  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    final muted = TextStyle(fontSize: 12, color: s.mute);
    return Padding(
      padding: EdgeInsets.only(bottom: boxed ? 10 : 2),
      child: Press((onPress) => Material(
        color: boxed ? s.soft : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          onHighlightChanged: onPress,
          child: Padding(
            padding: EdgeInsets.all(boxed ? 12 : 6),
            child: Row(children: [
              IconBox(icon, color: tint),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (sub.isNotEmpty) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
                  if (progress != null) Padding(padding: const EdgeInsets.only(top: 6), child: Meter(progress!, color: progressColor)),
                ]),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.32),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(value, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
                    if (note != null) Text(note!, style: muted),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      )),
    );
  }
}

class Meter extends StatelessWidget {
  const Meter(this.value, {super.key, this.color, this.track});
  final double value;
  final Color? color, track;
  @override
  Widget build(BuildContext context) => Grow((t) => LinearProgressIndicator(
        value: (value.isFinite ? value.clamp(0.0, 1.0) : 0.0) * t,
        minHeight: 6,
        borderRadius: BorderRadius.circular(3),
        color: color ?? Theme.of(context).colorScheme.primary,
        backgroundColor: track ?? context.skin.line,
      ));
}

class IconScreen extends StatefulWidget {
  const IconScreen(this.selected, {super.key, this.name = ''});
  final int selected;
  final String name;
  @override
  State<IconScreen> createState() => _IconScreenState();
}

class _IconScreenState extends State<IconScreen> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    final words = iconWords.split(' ');
    final query = _query.trim().toLowerCase();
    bool matches(int i, String text) => words[i].contains(text);
    final grouped = {
      for (final (name, icons) in iconGroups)
        if (query.isNotEmpty && name.toLowerCase().contains(query)) ...icons,
    };
    final all = {for (var i = 0; i < appIcons.length; i++) appIcons[i]: i}.values.toList();
    final found = [for (final i in all) if (query.isEmpty || matches(i, query) || grouped.contains(appIcons[i])) i];
    final parts = widget.name.toLowerCase().split(RegExp(r'[^a-z]+')).where((w) => w.length > 2);
    final related = {
      for (final (group, icons) in iconGroups)
        if (parts.any(group.toLowerCase().contains)) ...icons,
    };
    final suggested = {for (final i in all) if (parts.any((w) => matches(i, w))) i, for (final i in all) if (related.contains(appIcons[i])) i}.take(12).toList();

    Widget grid(List<int> icons) => Wrap(spacing: 4, runSpacing: 4, children: [
          for (final i in icons)
            IconButton(
              tooltip: words[i].replaceAll('_', ' '),
              isSelected: appIcons[i] == appIcons[widget.selected],
              style: IconButton.styleFrom(backgroundColor: appIcons[i] == appIcons[widget.selected] ? s.a : s.soft, foregroundColor: appIcons[i] == appIcons[widget.selected] ? onTint : s.ink),
              onPressed: () => Navigator.pop(context, i),
              icon: Icon(appIcons[i]),
            ),
        ]);

    return Sheet(title: 'Choose icon', close: true, children: [
      TextField(onChanged: (v) => setState(() => _query = v), decoration: const InputDecoration(hintText: 'Search icons', prefixIcon: Icon(Icons.search_rounded))),
      if (query.isEmpty && suggested.isNotEmpty) ...[Heading('Suggested for ${widget.name.trim()}'), grid(suggested)],
      Heading(query.isEmpty ? 'All icons' : 'Results'),
      if (found.isEmpty) Text('No icons match.', style: TextStyle(color: s.mute)) else grid(found),
    ]);
  }
}

Set<String> toggleCategory(Set<String> picked, Category c, [String? sub]) {
  final next = {...picked};
  if (sub == null) {
    final had = next.contains(c.name);
    next.removeWhere((e) => e == c.name || e.startsWith('${c.name}/'));
    if (!had) next.add(c.name);
    return next;
  }
  if (next.remove(c.name)) {
    next.addAll([for (final other in c.subs) if (other != sub) '${c.name}/$other']);
    return next;
  }
  final key = '${c.name}/$sub';
  if (!next.remove(key)) next.add(key);
  if (c.subs.isNotEmpty && c.subs.every((x) => next.contains('${c.name}/$x'))) {
    next.removeWhere((e) => e.startsWith('${c.name}/'));
    next.add(c.name);
  }
  return next;
}

class Chips extends StatelessWidget {
  const Chips(this.labels, {super.key, required this.selected, required this.onPick, this.tint});
  final List<String> labels;
  final Set<int> selected;
  final ValueChanged<int> onPick;
  final Color? tint;
  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final (i, label) in labels.indexed)
        Semantics(
          button: true,
          selected: selected.contains(i),
          child: Material(
            color: selected.contains(i) ? (tint ?? s.btn) : s.soft,
            shape: StadiumBorder(side: selected.contains(i) ? BorderSide.none : BorderSide(color: s.line)),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => onPick(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Text(label, style: TextStyle(fontSize: 13, fontWeight: selected.contains(i) ? FontWeight.w600 : null, color: selected.contains(i) ? (tint != null ? onTint : s.onBtn) : s.ink)),
              ),
            ),
          ),
        ),
    ]);
  }
}

class Segments extends StatelessWidget {
  const Segments(this.labels, {super.key, required this.selected, required this.onPick, this.ink, this.mute, this.dot, this.alignment = Alignment.centerLeft});
  final Color? ink, mute, dot;
  final Alignment alignment;
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onPick;
  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    final few = labels.length < 4;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final (i, label) in labels.indexed)
          Semantics(
            button: true,
            selected: i == selected,
            child: InkWell(
              onTap: () => onPick(i),
              child: Padding(
                padding: EdgeInsets.fromLTRB(i == 0 ? 0 : 9, 8, 9, 4),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 36),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      widthFactor: 1,
                      child: AnimatedDefaultTextStyle(
                        duration: motion(context, 220),
                        curve: Curves.easeOutCubic,
                        style: DefaultTextStyle.of(context).style.copyWith(
                            fontSize: i == selected ? (few ? 28 : 23) : (few ? 18 : 15),
                            fontWeight: i == selected ? FontWeight.w800 : FontWeight.w600,
                            color: i == selected ? ink ?? s.ink : mute ?? s.mute),
                        child: Text(label),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  AnimatedContainer(duration: motion(context, 220), width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: i == selected ? dot ?? s.good : Colors.transparent)),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

class BigButton extends StatelessWidget {
  const BigButton(this.label, {super.key, required this.onTap, this.fill, this.ink});
  final String label;
  final VoidCallback? onTap;
  final Color? fill, ink;
  @override
  Widget build(BuildContext context) => FilledButton(
        style: FilledButton.styleFrom(backgroundColor: fill ?? context.skin.btn, foregroundColor: ink ?? context.skin.onBtn, minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
        onPressed: onTap,
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      );
}

class Press extends StatefulWidget {
  const Press(this.builder, {super.key});
  final Widget Function(ValueChanged<bool> onPress) builder;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  var _down = false;

  @override
  Widget build(BuildContext context) => AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: motion(context, 110),
        curve: Curves.easeOut,
        child: widget.builder((v) => setState(() => _down = v)),
      );
}

class Tile extends StatelessWidget {
  const Tile({super.key, required this.color, required this.child, this.onTap, this.width, this.padding = const EdgeInsets.all(14)});
  final Color color;
  final Widget child;
  final VoidCallback? onTap;
  final double? width;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        child: Press((onPress) => Material(
              color: color,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: onTap,
                onHighlightChanged: onPress,
                child: Padding(padding: padding, child: DefaultTextStyle.merge(style: TextStyle(color: color == context.skin.soft ? context.skin.ink : onTint), child: child)),
              ),
            )),
      );
}

class Donut extends StatelessWidget {
  const Donut(this.parts, {super.key, required this.center, this.size = 220, this.stroke = 30, this.track});
  final List<(int, Color)> parts;
  final Widget center;
  final double size, stroke;
  final Color? track;
  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox.square(
          dimension: size,
          child: Grow((t) => CustomPaint(painter: _Arcs(parts, stroke, track ?? context.skin.line, t), child: Center(child: center))),
        ),
      );
}

class _Arcs extends CustomPainter {
  _Arcs(this.parts, this.stroke, this.track, this.grow);
  final List<(int, Color)> parts;
  final double stroke, grow;
  final Color track;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    final total = parts.fold(0, (s, p) => s + p.$1);
    if (total <= 0) return;
    var start = -math.pi / 2;
    for (final (value, color) in parts) {
      final sweep = value / total * math.pi * 2 * grow;
      canvas.drawArc(rect, start, sweep, false, paint..color = color);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_Arcs old) => true;
}

class Bars extends StatelessWidget {
  const Bars(this.values, {super.key, this.selected, this.onPick});
  final List<(String, int)> values;
  final int? selected;
  final ValueChanged<int>? onPick;
  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    final most = values.fold(1, (m, v) => math.max(m, v.$2));
    return Grow((t) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final (i, v) in values.indexed)
            Expanded(
              child: Semantics(
                label: '${v.$1} ${money(v.$2)}',
                button: onPick != null,
                selected: i == (selected ?? values.length - 1),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onPick == null ? null : () => onPick!(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Column(children: [
                      SizedBox(height: 96 - 96 * v.$2 / most * t),
                      Container(height: 4 + 96 * v.$2 / most * t, decoration: BoxDecoration(color: i == (selected ?? values.length - 1) ? Theme.of(context).colorScheme.primary : s.a, borderRadius: BorderRadius.circular(12))),
                      const SizedBox(height: 6),
                      Text(v.$1, style: TextStyle(fontSize: 11, color: s.mute)),
                    ]),
                  ),
                ),
              ),
            ),
        ]));
  }
}

class PickRow extends StatelessWidget {
  const PickRow({super.key, required this.icon, required this.tint, required this.label, required this.value, required this.onTap, this.slim = false});
  final bool slim;
  final IconData icon;
  final Color tint;
  final String label, value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Tile(
          color: context.skin.soft,
          padding: const EdgeInsets.all(12),
          onTap: onTap,
          child: Row(children: [
            if (!slim) ...[IconBox(icon, color: tint), const SizedBox(width: 12)],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: TextStyle(fontSize: 12, color: context.skin.mute)),
                Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
            if (!slim) Icon(Icons.chevron_right_rounded, color: context.skin.mute),
          ]),
        ),
      );
}

Future<String?> askText(BuildContext context, String title, [String initial = '']) {
  var value = initial;
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextFormField(initialValue: initial, autofocus: true, textCapitalization: TextCapitalization.sentences, onChanged: (v) => value = v),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(c, value.trim()), child: const Text('Save')),
      ],
    ),
  );
}

Future<String?> askName(BuildContext context, String title, [String initial = '']) async {
  final name = await askText(context, title, initial);
  if (name != null && name.contains('/') && context.mounted) toast(context, 'Enter a name without /');
  return name == null || name.isEmpty || name.contains('/') ? null : name;
}

class Spark extends StatelessWidget {
  const Spark(this.values, {super.key, required this.color, this.height = 36});
  final List<int> values;
  final Color color;
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: Grow((t) => CustomPaint(painter: _SparkPainter(values, color, t))),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.grow);
  final List<int> values;
  final Color color;
  final double grow;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final low = values.fold(0, math.min), high = values.fold(0, math.max);
    final range = high == low ? 1 : high - low;
    final shown = values.length == 1 ? [values.first, values.first] : values;
    Offset at(int i) => Offset(size.width * i / (shown.length - 1), size.height - 2 - (size.height - 4) * (shown[i] - low) * grow / range);
    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < shown.length; i++) {
      final a = at(i - 1), b = at(i), mid = (a.dx + b.dx) / 2;
      line.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0)]).createShader(Offset.zero & size));
    canvas.drawPath(line, Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5
      ..color = color);
  }

  @override
  bool shouldRepaint(_SparkPainter old) => true;
}

class Breakdown extends StatelessWidget {
  const Breakdown(this.parts, {super.key, this.subs = const {}});
  final Map<String, int> parts;
  final Map<String, Map<String, int>> subs;
  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    final total = parts.values.fold(0, (a, v) => a + v);
    if (total <= 0) return Text('Nothing spent in this period.', style: TextStyle(color: s.mute));
    final ordered = parts.entries.toList()..sort((a, b) => b.value - a.value);
    Color colour(int i) => [s.a, s.c, s.b, s.d][i % 4];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Row(spacing: 3, children: [
          for (final (i, e) in ordered.indexed) Expanded(flex: (e.value * 1000 ~/ total).clamp(10, 1000), child: Container(height: 16, color: colour(i))),
        ]),
      ),
      const SizedBox(height: 8),
      for (final (i, e) in ordered.indexed) ...[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            CircleAvatar(radius: 6, backgroundColor: colour(i)),
            const SizedBox(width: 10),
            Expanded(child: Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis)),
            Text('${e.value * 100 ~/ total}%', style: TextStyle(fontSize: 12, color: s.mute)),
            const SizedBox(width: 14),
            Text(money(e.value), style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        ),
        for (final x in (subs[e.key] ?? const <String, int>{}).entries.where((x) => x.key.isNotEmpty))
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 2, 0, 4),
            child: Row(children: [
              Expanded(child: Text(x.key, style: TextStyle(fontSize: 13, color: s.mute))),
              Text(money(x.value), style: TextStyle(fontSize: 13, color: s.mute)),
            ]),
          ),
      ],
    ]);
  }
}

Future<void> reorderSheet(BuildContext context, List<(String, String)> Function(Store) items, Future<void> Function(Store, int, int) move) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.skin.sheet,
      builder: (_) => SafeArea(
        child: Builder(builder: (c) {
          final store = c.store;
          return ReorderableListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            onReorderItem: (from, to) => guard(c, () => move(store, from, to)),
            children: [
              for (final (id, label) in items(store)) ListTile(key: ValueKey(id), title: Text(label), trailing: const Icon(Icons.drag_handle_rounded)),
            ],
          );
        }),
      ),
    );
