import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The moon as it looks on a tithi (0–29): growing from the right in the
/// bright half, shrinking to the left in the dark half, as seen from India.
class MoonPhase extends StatelessWidget {
  const MoonPhase({super.key, required this.tithi, required this.size});

  final int tithi;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _MoonPainter(tithi));
}

class _MoonPainter extends CustomPainter {
  _MoonPainter(this.tithi);

  final int tithi;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    // The sun–moon angle in the middle of the tithi.
    final angle = ((tithi % 30) + 0.5) * 12 * math.pi / 180;

    // Soft glow, then the unlit disc.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF3C4).withValues(alpha: 0.35),
            const Color(0x00FFF3C4),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final moon = r * 0.72;
    // The dark side as a shadow, so it suits any background.
    canvas.drawCircle(c, moon, Paint()..color = const Color(0x59000000));

    // The lit part: a half disc on the lit side, with the terminator an
    // ellipse that adds (gibbous) or cuts (crescent).
    canvas.save();
    canvas.translate(c.dx, c.dy);
    if (angle > math.pi) canvas.scale(-1, 1); // waning: lit on the left
    final a = angle > math.pi ? 2 * math.pi - angle : angle;
    final w = moon * math.cos(a).abs();
    final half = Rect.fromCircle(center: Offset.zero, radius: moon);
    final ellipse = Rect.fromCenter(
      center: Offset.zero,
      width: 2 * w,
      height: 2 * moon,
    );
    final lit = Path()
      ..moveTo(0, -moon)
      ..arcTo(half, -math.pi / 2, math.pi, false)
      ..arcTo(ellipse, math.pi / 2, a < math.pi / 2 ? -math.pi : math.pi, false)
      ..close();
    canvas.drawPath(
      lit,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.3, -0.3),
          colors: [Color(0xFFFFFBEA), Color(0xFFF3E2A9)],
        ).createShader(half),
    );
    canvas.restore();
    canvas.drawCircle(
      c,
      moon,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.03
        ..color = const Color(0x66FFF3C4),
    );
  }

  @override
  bool shouldRepaint(_MoonPainter old) => old.tithi != tithi;
}
