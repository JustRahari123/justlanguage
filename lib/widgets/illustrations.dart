import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'logo_data.dart';

/// Illustrations for JustLanguage.
///
/// The mascot and logo are the user's own images (supplied 2026-12-08):
/// a smiling open-book character holding a green flag, alone for the
/// mascot and inside a blue cloud outline for the logo. They are
/// embedded as base64 in logo_data.dart and shown as-is, never
/// recolored. The old code-drawn "Lingua" green face with a purple
/// graduation cap was removed at the user's request (2026-12-08).
/// The small theme drawings below (coffee cup, book, star) stay
/// code-drawn in one consistent bright style.
///
/// The mascot keeps one entrance motion (fade + rise, 600ms, once) —
/// never a loop, so it stays fast and never blocks tests.

const _green = Color(0xFF00BFA6); // mint (was Duolingo green)
const _orange = Color(0xFFF5A623); // amber
const _orangeDark = Color(0xFFB7791F);
const _orangeLight = Color(0xFFFFF3D6);
const _blue = Color(0xFF6D28D9); // royal violet
const _blueLight = Color(0xFFF3EFFC);
const _gold = Color(0xFFF5A623); // amber

/// The JustLanguage mascot: the user's smiling open-book
/// character (blue outline, green flag), from logo_data.dart.
/// [size] is the full width/height in logical pixels.
class JLMascot extends StatefulWidget {
  final double size;
  const JLMascot({super.key, this.size = 96});
  @override
  State<JLMascot> createState() => _JLMascotState();
}

class _JLMascotState extends State<JLMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600))
      ..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) => Opacity(
          opacity: _c.value,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - _c.value)),
            child: child,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.size * 0.22),
          child: Image.memory(
            base64Decode(jlMascotBase64),
            width: widget.size,
            height: widget.size,
            fit: BoxFit.cover,
          ),
        ),
      );
}

/// The mascot reacting to an answer — Duolingo video study
/// (2026-12-08): a right answer should feel encouraged and cheered
/// on, a wrong one corrected kindly, not just a green check.
/// Happy on correct (one pop + "Great job!"), encouraging on wrong
/// ("You can do it — keep going!"). One short pop (500ms, once),
/// then still — never a looping animation, so widget tests that
/// pumpAndSettle never hang on it.
class JLMascotReaction extends StatelessWidget {
  final bool correct;
  final double size;
  const JLMascotReaction({super.key, required this.correct, this.size = 48});
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.6, end: 1.0),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutBack,
            builder: (context, value, child) =>
                Transform.scale(scale: value, child: child),
            child: JLMascot(size: size),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              correct ? 'Great job!' : 'You can do it — keep going!',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Colors.white),
            ),
          ),
        ],
      );
}
class JLCoffeeCup extends StatelessWidget {
  final double size;
  const JLCoffeeCup({super.key, this.size = 48});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size), painter: _CoffeePainter());
}

class _CoffeePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final stroke = Paint()
      ..color = _orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * s
      ..strokeCap = StrokeCap.round;
    final cupFill = Paint()
      ..color = _orangeLight
      ..style = PaintingStyle.fill;
    final steamPaint = Paint()
      ..color = _green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * s
      ..strokeCap = StrokeCap.round;
    // Steam curls.
    for (final x in [35.0, 50.0, 65.0]) {
      final steam = Path()
        ..moveTo(x * s, 34 * s)
        ..quadraticBezierTo((x - 6) * s, 24 * s, x * s, 14 * s);
      canvas.drawPath(steam, steamPaint);
    }
    // Cup.
    final cup = Path()
      ..moveTo(20 * s, 40 * s)
      ..lineTo(24 * s, 78 * s)
      ..quadraticBezierTo(50 * s, 86 * s, 76 * s, 78 * s)
      ..lineTo(80 * s, 40 * s)
      ..close();
    canvas.drawPath(cup, cupFill);
    canvas.drawPath(cup, stroke);
    // Handle.
    canvas.drawArc(Rect.fromLTWH(78 * s, 48 * s, 16 * s, 20 * s),
        -1.2, 2.4, false, stroke);
    // Saucer.
    canvas.drawLine(
        Offset(16 * s, 90 * s), Offset(84 * s, 90 * s), stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Open book (Review done / empty state).
class JLBookOpen extends StatelessWidget {
  final double size;
  const JLBookOpen({super.key, this.size = 72});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * 0.7), painter: _BookPainter());
}

class _BookPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final stroke = Paint()
      ..color = _blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final bookFill = Paint()
      ..color = _blueLight
      ..style = PaintingStyle.fill;
    final book = Path()
      ..moveTo(50 * s, 22 * s)
      ..quadraticBezierTo(35 * s, 10 * s, 12 * s, 18 * s)
      ..lineTo(12 * s, 74 * s)
      ..quadraticBezierTo(35 * s, 66 * s, 50 * s, 78 * s)
      ..quadraticBezierTo(65 * s, 66 * s, 88 * s, 74 * s)
      ..lineTo(88 * s, 18 * s)
      ..quadraticBezierTo(65 * s, 10 * s, 50 * s, 22 * s);
    canvas.drawPath(book, bookFill);
    canvas.drawPath(book, stroke);
    canvas.drawLine(
        Offset(50 * s, 22 * s), Offset(50 * s, 78 * s), stroke);
    canvas.drawLine(
        Offset(22 * s, 34 * s), Offset(40 * s, 30 * s), stroke);
    canvas.drawLine(
        Offset(60 * s, 30 * s), Offset(78 * s, 34 * s), stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Star (quiz done / level up). Drawn, not an icon font, so it
/// matches the hand-drawn line style exactly.
class JLStar extends StatelessWidget {
  final double size;
  const JLStar({super.key, this.size = 48});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size), painter: _StarPainter());
}

class _StarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final stroke = Paint()
      ..color = _orangeDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final starFill = Paint()
      ..color = _gold
      ..style = PaintingStyle.fill;
    final cx = 50 * s, cy = 52 * s, rOuter = 38 * s, rInner = 16 * s;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? rOuter : rInner;
      final a = -math.pi / 2 + i * math.pi / 5;
      final x = cx + r * math.cos(a);
      final y = cy + r * math.sin(a);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, starFill);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
