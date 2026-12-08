import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Original, hand-coded illustrations for JustLanguage.
///
/// Raroque's rule: generic AI illustrations make an app feel
/// "vibe coded". Ours are drawn in code — one consistent style
/// (bright Duolingo-style colors: green, purple, orange, blue, gold),
/// zero image files, zero download, instant on low-end phones.
/// No copied art, no Midjourney, no cost. The user logo (black book
/// in a cloud) is a separate image asset — these drawings stay
/// colorful and original.
///
/// The mascot is "Lingua": a friendly face in a graduation cap.
/// One entrance motion (fade + rise, 600ms, once) — never a loop,
/// so it stays fast and never blocks tests.

const _ink = Color(0xFF3C3C3C);
const _green = Color(0xFF58CC02);
const _greenLight = Color(0xFFD7FFB8);
const _purple = Color(0xFFCE82FF);
const _purpleDark = Color(0xFFA568CC);
const _orange = Color(0xFFFF9600);
const _orangeDark = Color(0xFFE08600);
const _orangeLight = Color(0xFFFFE8CC);
const _blue = Color(0xFF1CB0F6);
const _blueLight = Color(0xFFDDF4FF);
const _gold = Color(0xFFFFC800);

/// Lingua, the JustLanguage mascot: face + graduation cap.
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
        child: CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _MascotPainter(),
        ),
      );
}

class _MascotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final stroke = Paint()
      ..color = _green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = _ink
      ..style = PaintingStyle.fill;
    final faceFill = Paint()
      ..color = _greenLight
      ..style = PaintingStyle.fill;
    final capFill = Paint()
      ..color = _purple
      ..style = PaintingStyle.fill;
    final capStroke = Paint()
      ..color = _purpleDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Face: light-green circle with a green outline.
    canvas.drawCircle(Offset(50 * s, 56 * s), 30 * s, faceFill);
    canvas.drawCircle(Offset(50 * s, 56 * s), 30 * s, stroke);
    // Eyes.
    canvas.drawCircle(Offset(40 * s, 52 * s), 2.5 * s, fill);
    canvas.drawCircle(Offset(60 * s, 52 * s), 2.5 * s, fill);
    // Smile.
    final smile = Path()
      ..moveTo(40 * s, 62 * s)
      ..quadraticBezierTo(50 * s, 72 * s, 60 * s, 62 * s);
    canvas.drawPath(smile, stroke);
    // Graduation cap: purple diamond + band, orange tassel.
    final cap = Path()
      ..moveTo(50 * s, 8 * s)
      ..lineTo(88 * s, 24 * s)
      ..lineTo(50 * s, 40 * s)
      ..lineTo(12 * s, 24 * s)
      ..close();
    canvas.drawPath(cap, capFill);
    final band = Path()
      ..moveTo(32 * s, 32 * s)
      ..lineTo(32 * s, 44 * s)
      ..quadraticBezierTo(50 * s, 52 * s, 68 * s, 44 * s)
      ..lineTo(68 * s, 32 * s);
    canvas.drawPath(band, capStroke);
    // Tassel.
    final tassel = Paint()
      ..color = _orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(88 * s, 24 * s), Offset(88 * s, 44 * s), tassel);
    canvas.drawCircle(Offset(88 * s, 47 * s), 2.5 * s, fill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Coffee cup (lesson theme: Food & Restaurant / A1-01).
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

/// Graduation cap (Pro Gate / level up).
class JLCap extends StatelessWidget {
  final double size;
  const JLCap({super.key, this.size = 64});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * 0.75), painter: _CapPainter());
}

class _CapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final stroke = Paint()
      ..color = _purpleDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = _purple
      ..style = PaintingStyle.fill;
    final cap = Path()
      ..moveTo(50 * s, 6 * s)
      ..lineTo(94 * s, 26 * s)
      ..lineTo(50 * s, 46 * s)
      ..lineTo(6 * s, 26 * s)
      ..close();
    canvas.drawPath(cap, fill);
    final band = Path()
      ..moveTo(30 * s, 36 * s)
      ..lineTo(30 * s, 54 * s)
      ..quadraticBezierTo(50 * s, 64 * s, 70 * s, 54 * s)
      ..lineTo(70 * s, 36 * s);
    canvas.drawPath(band, stroke);
    canvas.drawLine(
        Offset(94 * s, 26 * s), Offset(94 * s, 56 * s), stroke);
    canvas.drawCircle(Offset(94 * s, 60 * s), 3 * s, fill);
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
