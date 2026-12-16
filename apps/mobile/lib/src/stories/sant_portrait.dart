import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

/// A sant's portrait in a circle: artwork when the config has an image,
/// otherwise a simple painted likeness from the sant's look (headwear,
/// shawl, beard, tilak), eyes closed in devotion, before a golden halo.
class SantPortrait extends StatelessWidget {
  const SantPortrait({super.key, required this.sant, this.size = 120});

  final Sant? sant;
  final double size;

  @override
  Widget build(BuildContext context) {
    final look = sant?.look ?? const SantLook();
    final drawing = CustomPaint(
      size: Size.square(size),
      painter: _SantPainter(look),
    );
    final url = sant?.imageUrl;
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: url == null
            ? drawing
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => drawing,
              ),
      ),
    );
  }
}

Color _hex(String hex, Color fallback) {
  if (hex.length != 7 || !hex.startsWith('#')) return fallback;
  final v = int.tryParse(hex.substring(1), radix: 16);
  return v == null ? fallback : Color(0xFF000000 | v);
}

Color _shade(Color c, double t) => Color.lerp(c, Colors.black, t)!;

class _SantPainter extends CustomPainter {
  _SantPainter(this.look);

  final SantLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    Offset p(double x, double y) => Offset(x * s, y * s);
    Rect oval(double cx, double cy, double w, double h) =>
        Rect.fromCenter(center: p(cx, cy), width: w * s, height: h * s);
    Paint fill(Color c) => Paint()..color = c;
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * s
      ..strokeCap = StrokeCap.round;

    final skin = _hex(look.skin, const Color(0xFFC68642));
    final shawl = _hex(look.shawlColor, const Color(0xFFB85C1E));
    final wear = _hex(look.headwearColor, Colors.white);
    const hair = Color(0xFF3E2723);
    final ink = _shade(skin, 0.55);

    // Warm background and a golden halo.
    final bg = Offset.zero & size;
    canvas.drawRect(
      bg,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.25),
          colors: [Color(0xFFFFF4DC), Color(0xFFFFD9A8), Color(0xFFF4A65A)],
          stops: [0, 0.6, 1],
        ).createShader(bg),
    );
    canvas.drawCircle(p(0.5, 0.40), 0.31 * s, fill(const Color(0x55FFC94A)));
    canvas.drawCircle(
      p(0.5, 0.40),
      0.31 * s,
      stroke(const Color(0xAAFFB020), 0.014),
    );

    // A sari's pallu falls behind the face to the shoulders.
    if (look.headwear == 'pallu') {
      canvas.drawOval(oval(0.5, 0.47, 0.48, 0.56), fill(wear));
    }

    // Shoulders in a shawl, with a fold.
    canvas.drawOval(oval(0.5, 1.03, 0.98, 0.74), fill(shawl));
    final fold = Path()
      ..moveTo(0.30 * s, 0.74 * s)
      ..quadraticBezierTo(0.5 * s, 0.86 * s, 0.70 * s, 0.74 * s);
    canvas.drawPath(fold, stroke(_shade(shawl, 0.25), 0.014));

    // Neck, ears and face.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(0.44 * s, 0.52 * s, 0.56 * s, 0.70 * s),
        Radius.circular(0.04 * s),
      ),
      fill(_shade(skin, 0.12)),
    );
    canvas.drawOval(oval(0.345, 0.44, 0.05, 0.09), fill(_shade(skin, 0.08)));
    canvas.drawOval(oval(0.655, 0.44, 0.05, 0.09), fill(_shade(skin, 0.08)));
    canvas.drawOval(oval(0.5, 0.42, 0.31, 0.37), fill(skin));

    // Beard, framing the jaw.
    if (look.beard) {
      final beard = Path()
        ..moveTo(0.35 * s, 0.43 * s)
        ..quadraticBezierTo(0.36 * s, 0.66 * s, 0.5 * s, 0.68 * s)
        ..quadraticBezierTo(0.64 * s, 0.66 * s, 0.65 * s, 0.43 * s)
        ..quadraticBezierTo(0.60 * s, 0.53 * s, 0.5 * s, 0.53 * s)
        ..quadraticBezierTo(0.40 * s, 0.53 * s, 0.35 * s, 0.43 * s)
        ..close();
      canvas.drawPath(beard, fill(hair));
      // Moustache.
      final moustache = Path()
        ..moveTo(0.44 * s, 0.505 * s)
        ..quadraticBezierTo(0.5 * s, 0.48 * s, 0.56 * s, 0.505 * s);
      canvas.drawPath(moustache, stroke(hair, 0.02));
    } else {
      final smile = Path()
        ..moveTo(0.465 * s, 0.51 * s)
        ..quadraticBezierTo(0.5 * s, 0.53 * s, 0.535 * s, 0.51 * s);
      canvas.drawPath(smile, stroke(ink, 0.011));
    }

    // Eyes closed in devotion, and a hint of a nose.
    for (final x in [0.44, 0.56]) {
      final eye = Path()
        ..moveTo((x - 0.03) * s, 0.425 * s)
        ..quadraticBezierTo(x * s, 0.445 * s, (x + 0.03) * s, 0.425 * s);
      canvas.drawPath(eye, stroke(ink, 0.011));
    }
    canvas.drawLine(
      p(0.5, 0.44),
      p(0.495, 0.475),
      stroke(_shade(skin, 0.3), 0.008),
    );

    // Headwear.
    switch (look.headwear) {
      case 'pagdi':
        canvas.drawOval(oval(0.5, 0.265, 0.42, 0.22), fill(wear));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(0.325 * s, 0.25 * s, 0.675 * s, 0.33 * s),
            Radius.circular(0.04 * s),
          ),
          fill(wear),
        );
        final folds = _shade(wear, 0.18);
        for (final y in [0.22, 0.27]) {
          final f = Path()
            ..moveTo(0.34 * s, (y + 0.04) * s)
            ..quadraticBezierTo(
              0.5 * s,
              (y - 0.03) * s,
              0.66 * s,
              (y + 0.04) * s,
            );
          canvas.drawPath(f, stroke(folds, 0.012));
        }
      case 'topi':
        final cap = Path()
          ..moveTo(0.335 * s, 0.32 * s)
          ..quadraticBezierTo(0.34 * s, 0.17 * s, 0.5 * s, 0.11 * s)
          ..quadraticBezierTo(0.66 * s, 0.17 * s, 0.665 * s, 0.32 * s)
          ..close();
        canvas.drawPath(cap, fill(wear));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(0.33 * s, 0.29 * s, 0.67 * s, 0.335 * s),
            Radius.circular(0.02 * s),
          ),
          fill(_shade(wear, 0.15)),
        );
      case 'pallu':
        final top = Path()
          ..addArc(oval(0.5, 0.33, 0.40, 0.30), 3.14159, 3.14159)
          ..close();
        canvas.drawPath(top, fill(wear));
        canvas.drawPath(
          Path()..addArc(oval(0.5, 0.33, 0.40, 0.30), 3.4, 2.6),
          stroke(_shade(wear, 0.2), 0.012),
        );
        // Kunku.
        canvas.drawCircle(
          p(0.5, 0.355),
          0.018 * s,
          fill(const Color(0xFFC62828)),
        );
      default:
        // Hair, with a small jata knot.
        final hairline = Path()
          ..addArc(oval(0.5, 0.33, 0.33, 0.24), 3.14159, 3.14159)
          ..close();
        canvas.drawPath(hairline, fill(hair));
        canvas.drawCircle(p(0.5, 0.20), 0.045 * s, fill(hair));
    }

    // Tilak on the forehead.
    switch (look.tilak) {
      case 'vaishnav':
        final u = Path()
          ..moveTo(0.475 * s, 0.335 * s)
          ..lineTo(0.475 * s, 0.38 * s)
          ..quadraticBezierTo(0.5 * s, 0.405 * s, 0.525 * s, 0.38 * s)
          ..lineTo(0.525 * s, 0.335 * s);
        canvas.drawPath(u, stroke(const Color(0xFFFFF3C4), 0.012));
        canvas.drawLine(
          p(0.5, 0.34),
          p(0.5, 0.385),
          stroke(const Color(0xFFC62828), 0.01),
        );
      case 'shaiva':
        for (final y in [0.345, 0.362, 0.379]) {
          canvas.drawLine(
            p(0.45, y),
            p(0.55, y),
            stroke(const Color(0xFFF5F0E8), 0.008),
          );
        }
        canvas.drawCircle(
          p(0.5, 0.362),
          0.01 * s,
          fill(const Color(0xFFC62828)),
        );
    }
  }

  @override
  bool shouldRepaint(_SantPainter old) => old.look != look;
}
