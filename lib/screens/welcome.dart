import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ui.dart';
import 'accounts.dart';
import 'settings.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  var _choosing = false;

  Future<void> _fresh(BuildContext context) async {
    final store = context.store;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BanksScreen(setup: true)));
    await store.markWelcomed();
  }

  Future<void> _bring(BuildContext context, String title, String about) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(title: Text(title), content: Text(about), actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Choose file')),
      ]),
    );
    if (go == true && context.mounted) await importFile(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_choosing,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) setState(() => _choosing = false);
        },
        child: AnimatedSwitcher(duration: motion(context, 250), child: _choosing ? _choices(context) : _intro(context)),
      );

  Widget _intro(BuildContext context) {
    final s = context.skin;
    return Scaffold(
      key: const ValueKey('intro'),
      backgroundColor: s.a,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: ClipRect(child: Grow((t) => Opacity(opacity: t, child: Transform.scale(scale: 0.8 + 0.2 * t, child: CustomPaint(size: Size.infinite, painter: _Art(s))))))),
            const SizedBox(height: 16),
            const Text('koin.', style: TextStyle(fontSize: 34, height: 1.15, fontWeight: FontWeight.w800, color: onTint)),
            const SizedBox(height: 12),
            Text('Banks, cards and spends in one place, so you decide with confidence.', style: TextStyle(fontSize: 14, color: onTint.withValues(alpha: 0.8))),
            const SizedBox(height: 24),
            BigButton('Continue', fill: onTint, ink: Colors.white, onTap: () => setState(() => _choosing = true)),
          ]),
        ),
      ),
    );
  }

  Widget _choices(BuildContext context) {
    final s = context.skin;
    Widget choice(int n, Color color, String title, String sub, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Tile(
            color: color,
            padding: const EdgeInsets.all(22),
            onTap: onTap,
            child: Row(children: [
              Text('$n', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
              const SizedBox(width: 18),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  Text(sub, style: const TextStyle(fontSize: 13)),
                ]),
              ),
            ]),
          ),
        );
    return Scaffold(
      key: const ValueKey('choices'),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: risen([
          const Align(alignment: Alignment.centerLeft, child: Logo(size: 64)),
          const SizedBox(height: 20),
          const Text('Welcome to Koin', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
          Text('How would you like to start?', style: TextStyle(fontSize: 16, color: s.mute)),
          const SizedBox(height: 24),
          choice(1, s.a, 'Start fresh', 'Add your bank and cash', () => _fresh(context)),
          choice(2, s.b, 'Bring my data', 'From a CSV or another app', () => _bring(context, 'Bring my data', 'Koin reads a wallet backup file, or a CSV with the columns Date, Transaction, Account, Amount_INR, Category, Subcategory and Note.')),
          choice(3, s.d, 'Restore a backup', 'Moving from another phone', () => _bring(context, 'Restore a backup', 'Pick the koin-date.json file you saved with Export backup.')),
          const SizedBox(height: 10),
          Text('No account needed. Koin has no internet access, but your phone\'s own backup may keep a copy.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: s.mute)),
        ])),
      ),
    );
  }
}

class _Art extends CustomPainter {
  _Art(this.s);
  final Skin s;
  @override
  void paint(Canvas canvas, Size size) {
    final k = math.min(size.width / 300, size.height / 340);
    canvas.translate((size.width - 300 * k) / 2, (size.height - 340 * k) / 2);
    canvas.scale(k);
    Paint fill(Color c) => Paint()..color = c;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..color = onTint;
    final circle = Rect.fromCircle(center: const Offset(150, 190), radius: 96);
    canvas.drawCircle(const Offset(30, 110), 62, fill(s.b));
    canvas.drawCircle(const Offset(30, 110), 62, line);
    canvas.drawCircle(const Offset(150, 190), 96, line);
    canvas.drawArc(circle, math.pi, math.pi / 2, true, fill(onTint));
    canvas.drawArc(circle, 0, math.pi / 2, true, Paint()..shader = const LinearGradient(colors: [Color(0xFFF6B8E0), Color(0xFFC9B8F8), Color(0xFFA8E6E0), Color(0xFFF4EBA6)]).createShader(const Rect.fromLTWH(150, 190, 96, 96)));
    canvas.drawCircle(const Offset(300, 90), 180, line);
    canvas.drawCircle(const Offset(215, 70), 20, fill(s.d));
    canvas.drawCircle(const Offset(215, 70), 20, line);
  }

  @override
  bool shouldRepaint(_Art old) => old.s != s;
}
