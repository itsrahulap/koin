import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ui.dart';
import 'accounts.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _pages = PageController();

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() => _pages.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut);

  Future<void> _start() async {
    final navigator = Navigator.of(context);
    final store = context.store;
    navigator.push(MaterialPageRoute<void>(builder: (_) => const BanksScreen(setup: true)));
    await store.markWelcomed();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.skin;
    Widget page(Color background, Color ink, int art, String title, String body, String action, VoidCallback onTap) => ColoredBox(
          color: background,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: LayoutBuilder(
                builder: (_, box) => Column(children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (art == 0) ...[const Logo(size: 52), const SizedBox(height: 12)],
                        SizedBox(width: double.infinity, height: box.maxHeight * 0.45, child: ClipRect(child: Grow((t) => Opacity(opacity: t, child: Transform.scale(scale: 0.8 + 0.2 * t, child: CustomPaint(painter: _Art(art, s))))))),
                        const SizedBox(height: 16),
                        Text(title, style: TextStyle(fontSize: 34, height: 1.15, fontWeight: FontWeight.w800, color: ink)),
                        const SizedBox(height: 12),
                        Text(body, style: TextStyle(fontSize: 14, color: ink.withValues(alpha: 0.8))),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 24),
                  BigButton(action, onTap: onTap, fill: art == 0 ? s.b : onTint, ink: art == 0 ? onTint : Colors.white),
                ]),
              ),
            ),
          ),
        );
    return Scaffold(
      body: PageView(controller: _pages, children: [
        page(s.hero, s.onHero, 0, 'Knowing your\nmoney is easy', 'Add a spend in two taps and see where the month went.', 'Get started', _next),
        page(s.a, onTint, 1, 'koin.', 'Banks, cards and spends in one place, so you decide with confidence.', 'Continue', _next),
        page(s.d, onTint, 2, 'Get more from\nyour money', 'Add your banks and cards once. The first of each is picked for you.', 'Set up banks and cards', _start),
      ]),
    );
  }
}

class _Art extends CustomPainter {
  _Art(this.art, this.s);
  final int art;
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
    if (art == 0) {
      canvas.drawCircle(const Offset(70, 0), 140, fill(s.b));
      canvas.drawCircle(const Offset(270, 80), 54, fill(s.c));
      canvas.drawCircle(const Offset(150, 210), 130, fill(s.a));
      canvas.save();
      canvas.translate(60, 250);
      canvas.rotate(math.pi / 4);
      canvas.drawRect(const Rect.fromLTWH(-13, -13, 26, 26), fill(s.b));
      canvas.restore();
    } else if (art == 1) {
      canvas.drawCircle(const Offset(30, 110), 62, fill(s.b));
      canvas.drawCircle(const Offset(30, 110), 62, line);
      canvas.drawCircle(const Offset(150, 190), 96, line);
      canvas.drawArc(Rect.fromCircle(center: const Offset(150, 190), radius: 96), math.pi, math.pi / 2, true, fill(onTint));
      canvas.drawArc(Rect.fromCircle(center: const Offset(150, 190), radius: 96), 0, math.pi / 2, true, Paint()..shader = const LinearGradient(colors: [Color(0xFFF6B8E0), Color(0xFFC9B8F8), Color(0xFFA8E6E0), Color(0xFFF4EBA6)]).createShader(const Rect.fromLTWH(150, 190, 96, 96)));
      canvas.drawCircle(const Offset(300, 90), 180, line);
      canvas.drawCircle(const Offset(215, 70), 20, fill(s.d));
      canvas.drawCircle(const Offset(215, 70), 20, line);
    } else {
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 44;
      final circle = Rect.fromCircle(center: const Offset(170, 120), radius: 82);
      canvas.drawArc(circle, 0, math.pi * 2, false, ring..color = s.b);
      canvas.drawArc(circle, 0.3, 1.4, false, ring..color = onTint);
      canvas.save();
      canvas.translate(120, 250);
      canvas.rotate(-0.14);
      final card = RRect.fromRectAndRadius(const Rect.fromLTWH(-80, -50, 160, 100), const Radius.circular(16));
      canvas.drawRRect(card, fill(s.a));
      canvas.drawRRect(card, line);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-62, -28, 32, 24), const Radius.circular(5)), fill(onTint));
      canvas.drawLine(const Offset(-62, 26), const Offset(50, 26), line);
      canvas.restore();
      canvas.drawPath(Path()..moveTo(20, 80)..cubicTo(60, 20, 90, 50, 95, 110), line);
      canvas.drawCircle(const Offset(20, 80), 9, fill(onTint));
      canvas.drawCircle(const Offset(265, 270), 16, fill(s.a));
      canvas.drawCircle(const Offset(265, 270), 16, line);
    }
  }

  @override
  bool shouldRepaint(_Art old) => old.s != s;
}
