import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Hand-drawn devotional motifs for cards. All are painted in code, so there
/// are no image assets to license and they stay sharp at any size.

const _marigold = Color(0xFFFFA000);
const _marigoldDeep = Color(0xFFF57C00);
const _leaf = Color(0xFF2E7D32);
const _leafLight = Color(0xFF66BB6A);

/// An oil lamp with a glowing flame.
class Diya extends StatelessWidget {
  const Diya({
    super.key,
    this.size = 120,
    required this.body,
    required this.rim,
  });

  final double size;
  final Color body, rim;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _DiyaPainter(body, rim)),
  );
}

class _DiyaPainter extends CustomPainter {
  _DiyaPainter(this.body, this.rim);

  final Color body, rim;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    // Glow behind the flame.
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.36),
      w * 0.3,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                _marigold.withValues(alpha: 0.55),
                _marigold.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(
                center: Offset(w * 0.5, h * 0.36),
                radius: w * 0.3,
              ),
            ),
    );
    // Flame: a teardrop.
    final flame = Path()
      ..moveTo(w * 0.5, h * 0.12)
      ..cubicTo(w * 0.6, h * 0.3, w * 0.62, h * 0.44, w * 0.5, h * 0.52)
      ..cubicTo(w * 0.38, h * 0.44, w * 0.4, h * 0.3, w * 0.5, h * 0.12);
    canvas.drawPath(
      flame,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF59D), Color(0xFFFFB300), Color(0xFFE65100)],
        ).createShader(Rect.fromLTWH(w * 0.38, h * 0.12, w * 0.24, h * 0.4)),
    );
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.44),
      w * 0.035,
      Paint()..color = const Color(0xFFFFFDE7),
    );
    // Bowl: a wide crescent with a pointed spout on the right.
    final bowl = Path()
      ..moveTo(w * 0.12, h * 0.58)
      ..quadraticBezierTo(w * 0.5, h * 0.64, w * 0.9, h * 0.52)
      ..quadraticBezierTo(w * 0.8, h * 0.62, w * 0.76, h * 0.66)
      ..quadraticBezierTo(w * 0.62, h * 0.86, w * 0.42, h * 0.84)
      ..quadraticBezierTo(w * 0.18, h * 0.8, w * 0.12, h * 0.58)
      ..close();
    canvas.drawPath(
      bowl,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [rim, body],
        ).createShader(Rect.fromLTWH(0, h * 0.52, w, h * 0.34)),
    );
    // Rim and dots.
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.12, h * 0.58)
        ..quadraticBezierTo(w * 0.5, h * 0.64, w * 0.9, h * 0.52),
      Paint()
        ..color = rim
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(
        Offset(w * (0.28 + i * 0.09), h * (0.72 + (i == 2 ? 0.02 : 0))),
        w * 0.018,
        Paint()..color = rim.withValues(alpha: 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(_DiyaPainter old) => old.body != body || old.rim != rim;
}

/// A kalash: a pot with mango leaves and a coconut, for pujas and griha pravesh.
class Kalash extends StatelessWidget {
  const Kalash({
    super.key,
    this.size = 130,
    required this.body,
    required this.band,
  });

  final double size;
  final Color body, band;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _KalashPainter(body, band)),
  );
}

class _KalashPainter extends CustomPainter {
  _KalashPainter(this.body, this.band);

  final Color body, band;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    // Mango leaves fanning out from the neck.
    for (var i = -2; i <= 2; i++) {
      canvas.save();
      canvas.translate(w * 0.5, h * 0.4);
      canvas.rotate(i * 0.42);
      final leaf = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(w * 0.09, -h * 0.13, 0, -h * 0.3)
        ..quadraticBezierTo(-w * 0.09, -h * 0.13, 0, 0);
      canvas.drawPath(leaf, Paint()..color = i.isEven ? _leaf : _leafLight);
      canvas.drawLine(
        Offset.zero,
        Offset(0, -h * 0.27),
        Paint()
          ..color = const Color(0x55FFFFFF)
          ..strokeWidth = w * 0.006,
      );
      canvas.restore();
    }
    // Coconut.
    final coconut = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.27),
      width: w * 0.22,
      height: h * 0.24,
    );
    canvas.drawOval(
      coconut,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          colors: [Color(0xFFB07A4A), Color(0xFF6D4224)],
        ).createShader(coconut),
    );
    // Pot.
    final pot = Path()
      ..moveTo(w * 0.38, h * 0.42)
      ..lineTo(w * 0.62, h * 0.42)
      ..quadraticBezierTo(w * 0.6, h * 0.48, w * 0.66, h * 0.5)
      ..cubicTo(w * 0.9, h * 0.58, w * 0.86, h * 0.9, w * 0.5, h * 0.92)
      ..cubicTo(w * 0.14, h * 0.9, w * 0.1, h * 0.58, w * 0.34, h * 0.5)
      ..quadraticBezierTo(w * 0.4, h * 0.48, w * 0.38, h * 0.42)
      ..close();
    canvas.drawPath(
      pot,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(body, Colors.white, 0.25)!,
            body,
            Color.lerp(body, Colors.black, 0.25)!,
          ],
        ).createShader(Rect.fromLTWH(w * 0.12, h * 0.42, w * 0.76, h * 0.5)),
    );
    // Rim and decorative band with dots.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.34, h * 0.4, w * 0.32, h * 0.04),
        Radius.circular(w * 0.02),
      ),
      Paint()..color = band,
    );
    final bandPaint = Paint()
      ..color = band
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * 0.025;
    canvas.drawArc(
      Rect.fromLTWH(w * 0.18, h * 0.5, w * 0.64, h * 0.3),
      0.35,
      math.pi - 0.7,
      false,
      bandPaint,
    );
    for (var i = 0; i < 5; i++) {
      final a = 0.55 + i * (math.pi - 1.1) / 4;
      canvas.drawCircle(
        Offset(
          w * 0.5 + math.cos(a) * w * 0.32,
          h * 0.65 + math.sin(a) * h * 0.15 + h * 0.06,
        ),
        w * 0.02,
        Paint()..color = band,
      );
    }
    // A vermilion tilak dot.
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.64),
      w * 0.035,
      Paint()..color = const Color(0xFFD32F2F),
    );
  }

  @override
  bool shouldRepaint(_KalashPainter old) =>
      old.body != body || old.band != band;
}

/// A marigold garland hung in scallops across the top of a card.
class Toran extends StatelessWidget {
  const Toran({super.key, this.height = 70});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: CustomPaint(painter: _ToranPainter()),
  );
}

class _ToranPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final r = s.height * 0.13;
    final scallops = (s.width / (s.height * 1.4)).round().clamp(3, 12);
    final step = s.width / scallops;
    // String.
    canvas.drawLine(
      Offset(0, r),
      Offset(s.width, r),
      Paint()
        ..color = _marigoldDeep
        ..strokeWidth = r * 0.3,
    );
    for (var i = 0; i < scallops; i++) {
      final x0 = i * step;
      // Flowers along a sagging curve.
      const n = 7;
      for (var j = 0; j <= n; j++) {
        final t = j / n;
        final x = x0 + t * step;
        final y = r + math.sin(t * math.pi) * s.height * 0.42;
        _flower(canvas, Offset(x, y), r, j.isEven ? _marigoldDeep : _marigold);
      }
      // A mango leaf hanging from the lowest point.
      final c = Offset(x0 + step / 2, r + s.height * 0.42 + r);
      final leaf = Path()
        ..moveTo(c.dx, c.dy)
        ..quadraticBezierTo(
          c.dx + r * 1.1,
          c.dy + r * 1.6,
          c.dx,
          c.dy + r * 3.2,
        )
        ..quadraticBezierTo(c.dx - r * 1.1, c.dy + r * 1.6, c.dx, c.dy);
      canvas.drawPath(leaf, Paint()..color = _leaf);
    }
  }

  void _flower(Canvas canvas, Offset c, double r, Color color) {
    for (var k = 0; k < 8; k++) {
      final a = k * math.pi / 4;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * r * 0.55,
        r * 0.55,
        Paint()..color = color,
      );
    }
    canvas.drawCircle(
      c,
      r * 0.45,
      Paint()..color = Color.lerp(color, Colors.brown, 0.35)!,
    );
  }

  @override
  bool shouldRepaint(_ToranPainter old) => false;
}

/// A filled rangoli: rings of coloured petals.
class Rangoli extends StatelessWidget {
  const Rangoli({
    super.key,
    this.size = 200,
    required this.colors,
    this.opacity = 1,
  });

  final double size;
  final List<Color> colors;
  final double opacity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Opacity(
      opacity: opacity,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _RangoliPainter(colors)),
      ),
    ),
  );
}

class _RangoliPainter extends CustomPainter {
  _RangoliPainter(this.colors);

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    var ring = 0;
    for (final (radius, count, length) in [
      (1.0, 24, 0.24),
      (0.74, 16, 0.26),
      (0.48, 8, 0.28),
    ]) {
      final color = colors[ring % colors.length];
      final other = colors[(ring + 1) % colors.length];
      for (var i = 0; i < count; i++) {
        final a = 2 * math.pi * (i + ring * 0.5) / count;
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(a);
        final petal = Path()
          ..moveTo(0, -r * (radius - length))
          ..quadraticBezierTo(
            r * length * 0.45,
            -r * (radius - length / 2),
            0,
            -r * radius,
          )
          ..quadraticBezierTo(
            -r * length * 0.45,
            -r * (radius - length / 2),
            0,
            -r * (radius - length),
          );
        canvas.drawPath(petal, Paint()..color = i.isEven ? color : other);
        canvas.drawCircle(
          Offset(0, -r * (radius + 0.04)),
          r * 0.02,
          Paint()..color = other,
        );
        canvas.restore();
      }
      ring++;
    }
    canvas.drawCircle(c, r * 0.2, Paint()..color = colors.first);
    canvas.drawCircle(c, r * 0.12, Paint()..color = colors[1 % colors.length]);
    canvas.drawCircle(c, r * 0.05, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_RangoliPainter old) => old.colors != colors;
}
