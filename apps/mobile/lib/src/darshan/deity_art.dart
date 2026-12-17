import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A painted picture of a deity, by darshan key, in the flat warm style of
/// the sant portraits: Ganesh's face, the Shivling, Vitthal on the brick,
/// Datta's padukas, Devi's face, Maruti's gada and Surya's disc. Drawn on a
/// clear background, to sit inside the darshan halo.
class DeityArt extends StatelessWidget {
  const DeityArt({
    super.key,
    required this.deityKey,
    required this.size,
    this.accent = const Color(0xFFFFC94A),
  });

  final String deityKey;
  final double size;

  /// The deity's gold, for crowns and ornaments.
  final Color accent;

  /// Whether [deityKey] has a drawing; others show their symbol instead.
  static bool has(String key) => _painters.containsKey(key);

  static final Map<String, void Function(_Pen)> _painters = {
    'ganesh': _ganesh,
    'shiv': _shiv,
    'vitthal': _vitthal,
    'datta': _datta,
    'devi': _devi,
    'hanuman': _hanuman,
    'surya': _surya,
  };

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _DeityPainter(_painters[deityKey], accent),
  );
}

class _DeityPainter extends CustomPainter {
  _DeityPainter(this.draw, this.gold);

  final void Function(_Pen)? draw;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) => draw?.call(_Pen(canvas, size, gold));

  @override
  bool shouldRepaint(_DeityPainter old) => old.draw != draw || old.gold != gold;
}

/// Drawing helpers in a unit square: (0, 0) top left, (1, 1) bottom right.
class _Pen {
  _Pen(this.c, Size size, this.gold) : s = size.width;

  final Canvas c;
  final double s;
  final Color gold;

  Offset p(double x, double y) => Offset(x * s, y * s);

  Rect oval(double cx, double cy, double w, double h) =>
      Rect.fromCenter(center: p(cx, cy), width: w * s, height: h * s);

  Paint fill(Color color) => Paint()
    ..color = color
    ..isAntiAlias = true;

  Paint line(Color color, double w) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = w * s
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint shade(
    Rect r,
    List<Color> colors, {
    Alignment center = Alignment.center,
  }) => Paint()
    ..shader = RadialGradient(center: center, colors: colors).createShader(r);

  /// A path through unit points.
  Path path(List<List<double>> pts, {bool close = true}) {
    final out = Path()..moveTo(pts[0][0] * s, pts[0][1] * s);
    for (final q in pts.skip(1)) {
      out.lineTo(q[0] * s, q[1] * s);
    }
    if (close) out.close();
    return out;
  }

  void dot(double x, double y, double r, Color color) =>
      c.drawCircle(p(x, y), r * s, fill(color));

  /// A string of small beads along an arc under (cx, cy).
  void beads(
    double cx,
    double cy,
    double rx,
    double ry,
    int n,
    double r,
    Color color, {
    double from = 0.15,
    double to = 0.85,
  }) {
    for (var i = 0; i < n; i++) {
      final t = math.pi * (from + (to - from) * i / (n - 1));
      dot(cx - rx * math.cos(t), cy + ry * math.sin(t), r, color);
    }
  }

  /// Lotus petals fanned out from (cx, cy).
  void lotus(double cx, double cy, double w, Color petal, Color edge) {
    for (final (a, scale) in [
      (-70.0, 0.8),
      (70.0, 0.8),
      (-40.0, 0.95),
      (40.0, 0.95),
      (0.0, 1.0),
    ]) {
      c.save();
      c.translate(cx * s, cy * s);
      c.rotate(a * math.pi / 180);
      final r = Rect.fromCenter(
        center: Offset(0, -w * 0.32 * scale * s),
        width: w * 0.34 * s,
        height: w * 0.62 * scale * s,
      );
      final leaf = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(r.left - r.width * 0.2, r.center.dy, 0, r.top)
        ..quadraticBezierTo(r.right + r.width * 0.2, r.center.dy, 0, 0)
        ..close();
      c.drawPath(leaf, fill(petal));
      c.drawPath(leaf, line(edge, 0.008));
      c.restore();
    }
  }
}

Color _dark(Color c, double t) => Color.lerp(c, Colors.black, t)!;
Color _light(Color c, double t) => Color.lerp(c, Colors.white, t)!;

const _kumkum = Color(0xFFD7261E);
const _ink = Color(0xFF2B1A12);

// ---------------------------------------------------------------- Ganesh --

void _ganesh(_Pen d) {
  const skin = Color(0xFFF2852A); // शेंदूर orange
  final deep = _dark(skin, 0.28);
  final c = d.c;

  // Shoulders in a red dupatta, with a gold necklace.
  c.drawOval(d.oval(0.5, 1.02, 0.9, 0.52), d.fill(const Color(0xFFB71C1C)));
  c.drawOval(d.oval(0.5, 0.98, 0.58, 0.44), d.fill(skin));
  d.beads(0.5, 0.80, 0.2, 0.1, 9, 0.016, d.gold, from: 0.05, to: 0.95);

  // Big ears.
  for (final x in [0.22, 0.78]) {
    c.drawOval(d.oval(x, 0.45, 0.30, 0.36), d.fill(deep));
    c.drawOval(d.oval(x, 0.45, 0.24, 0.29), d.fill(skin));
    c.drawOval(d.oval(x, 0.46, 0.13, 0.17), d.fill(_light(skin, 0.25)));
  }

  // Head.
  final head = d.oval(0.5, 0.43, 0.40, 0.34);
  c.drawOval(
    head,
    d.shade(head, [_light(skin, 0.2), skin], center: const Alignment(0, -0.4)),
  );

  // Mukut: a band, then rounded tiers narrowing to a finial.
  final band = RRect.fromRectAndRadius(
    Rect.fromLTRB(0.33 * d.s, 0.26 * d.s, 0.67 * d.s, 0.33 * d.s),
    Radius.circular(0.02 * d.s),
  );
  for (final (top, half) in [(0.19, 0.14), (0.125, 0.10), (0.07, 0.06)]) {
    final tier = Path()
      ..moveTo((0.5 - half - 0.02) * d.s, (top + 0.075) * d.s)
      ..quadraticBezierTo(
        0.5 * d.s,
        (top - 0.05) * d.s,
        (0.5 + half + 0.02) * d.s,
        (top + 0.075) * d.s,
      )
      ..close();
    c.drawPath(tier, d.fill(d.gold));
    c.drawPath(tier, d.line(_dark(d.gold, 0.35), 0.007));
  }
  c.drawRRect(band, d.fill(d.gold));
  c.drawRRect(band, d.line(_dark(d.gold, 0.35), 0.007));
  for (final x in [0.39, 0.45, 0.55, 0.61]) {
    d.dot(x, 0.295, 0.009, _dark(d.gold, 0.3));
  }
  d.dot(0.5, 0.295, 0.024, _kumkum);
  d.dot(0.5, 0.2, 0.016, const Color(0xFF2E7D32));
  d.dot(0.5, 0.035, 0.016, d.gold);

  // Tilak and eyes, gently open.
  c.drawLine(d.p(0.47, 0.345), d.p(0.53, 0.345), d.line(_kumkum, 0.012));
  d.dot(0.5, 0.365, 0.012, _kumkum);
  for (final x in [0.43, 0.57]) {
    c.drawOval(d.oval(x, 0.41, 0.07, 0.04), d.fill(Colors.white));
    d.dot(x, 0.412, 0.013, _ink);
    c.drawArc(
      d.oval(x, 0.41, 0.08, 0.05),
      math.pi * 1.05,
      math.pi * 0.9,
      false,
      d.line(_dark(skin, 0.5), 0.008),
    );
  }

  // One tusk.
  c.drawPath(
    d.path([
      [0.41, 0.50],
      [0.36, 0.58],
      [0.385, 0.585],
      [0.45, 0.52],
    ]),
    d.fill(const Color(0xFFFFF8E1)),
  );

  // The trunk, curling to his left around a modak.
  final trunk = Path()
    ..moveTo(0.5 * d.s, 0.47 * d.s)
    ..cubicTo(
      0.50 * d.s,
      0.60 * d.s,
      0.47 * d.s,
      0.70 * d.s,
      0.55 * d.s,
      0.76 * d.s,
    )
    ..quadraticBezierTo(0.64 * d.s, 0.80 * d.s, 0.66 * d.s, 0.71 * d.s);
  c.drawPath(trunk, d.line(deep, 0.115));
  c.drawPath(trunk, d.line(skin, 0.09));
  for (final y in [0.53, 0.58, 0.63]) {
    c.drawLine(d.p(0.465, y), d.p(0.535, y), d.line(deep, 0.006));
  }
  // Modak: a rounded dumpling, pleated to a point.
  final modak = Path()
    ..moveTo(0.70 * d.s, 0.555 * d.s)
    ..cubicTo(
      0.73 * d.s,
      0.60 * d.s,
      0.785 * d.s,
      0.64 * d.s,
      0.765 * d.s,
      0.685 * d.s,
    )
    ..quadraticBezierTo(0.70 * d.s, 0.735 * d.s, 0.635 * d.s, 0.685 * d.s)
    ..cubicTo(
      0.615 * d.s,
      0.64 * d.s,
      0.67 * d.s,
      0.60 * d.s,
      0.70 * d.s,
      0.555 * d.s,
    )
    ..close();
  c.drawPath(modak, d.fill(const Color(0xFFFFF3D6)));
  c.drawPath(modak, d.line(const Color(0xFFD9A441), 0.007));
  for (final dx in [-0.035, 0.0, 0.035]) {
    c.drawLine(
      d.p(0.70, 0.57),
      d.p(0.70 + dx, 0.70),
      d.line(const Color(0xFFD9A441), 0.005),
    );
  }
}

// ------------------------------------------------------------------ Shiv --

void _shiv(_Pen d) {
  final c = d.c;
  const stone = Color(0xFF4E5D7E);

  // Crescent moon.
  final moon = Path.combine(
    PathOperation.difference,
    Path()..addOval(d.oval(0.22, 0.20, 0.18, 0.18)),
    Path()..addOval(d.oval(0.26, 0.17, 0.16, 0.16)),
  );
  c.drawPath(moon, d.fill(const Color(0xFFFFF6D8)));

  // Trishul behind, with a damru.
  final g = d.line(d.gold, 0.022);
  c.drawLine(d.p(0.70, 0.86), d.p(0.70, 0.18), g);
  c.drawLine(d.p(0.70, 0.18), d.p(0.70, 0.08), d.line(d.gold, 0.018));
  final prongs = Path()
    ..moveTo(0.60 * d.s, 0.10 * d.s)
    ..quadraticBezierTo(0.60 * d.s, 0.24 * d.s, 0.70 * d.s, 0.24 * d.s)
    ..quadraticBezierTo(0.80 * d.s, 0.24 * d.s, 0.80 * d.s, 0.10 * d.s);
  c.drawPath(prongs, d.line(d.gold, 0.018));
  final damru = d.path([
    [0.73, 0.29],
    [0.81, 0.29],
    [0.77, 0.335],
    [0.81, 0.38],
    [0.73, 0.38],
    [0.77, 0.335],
  ]);
  c.drawPath(damru, d.fill(const Color(0xFFB5651D)));
  c.drawLine(d.p(0.735, 0.335), d.p(0.805, 0.335), d.line(_kumkum, 0.008));

  // Pedestal and the yoni base, its spout to the north (here, right).
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(0.28 * d.s, 0.79 * d.s, 0.66 * d.s, 0.92 * d.s),
      Radius.circular(0.02 * d.s),
    ),
    d.fill(_dark(stone, 0.3)),
  );
  c.drawPath(
    d.path([
      [0.70, 0.735],
      [0.93, 0.765],
      [0.93, 0.805],
      [0.70, 0.815],
    ]),
    d.fill(_dark(stone, 0.12)),
  );
  c.drawOval(d.oval(0.47, 0.775, 0.58, 0.15), d.fill(_dark(stone, 0.12)));
  c.drawOval(d.oval(0.47, 0.765, 0.50, 0.10), d.fill(_light(stone, 0.12)));

  // The linga, polished stone with a highlight.
  final linga = Path()
    ..moveTo(0.38 * d.s, 0.77 * d.s)
    ..lineTo(0.38 * d.s, 0.50 * d.s)
    ..arcToPoint(
      Offset(0.56 * d.s, 0.50 * d.s),
      radius: Radius.circular(0.09 * d.s),
    )
    ..lineTo(0.56 * d.s, 0.77 * d.s)
    ..close();
  final lr = d.oval(0.47, 0.6, 0.2, 0.36);
  c.drawPath(
    linga,
    d.shade(lr, [
      _light(stone, 0.3),
      _dark(stone, 0.2),
    ], center: const Alignment(-0.5, -0.5)),
  );

  // Tripundra: three lines of ash and a red dot.
  for (final y in [0.555, 0.585, 0.615]) {
    c.drawLine(
      d.p(0.40, y),
      d.p(0.54, y),
      d.line(const Color(0xFFF5F5F5), 0.012),
    );
  }
  d.dot(0.47, 0.585, 0.014, _kumkum);

  // A bel leaf on top, and flowers on the base.
  for (final a in [-50.0, 0.0, 50.0]) {
    c.save();
    c.translate(0.47 * d.s, 0.44 * d.s);
    c.rotate(a * math.pi / 180);
    c.drawOval(
      Rect.fromCenter(
        center: Offset(0, -0.04 * d.s),
        width: 0.045 * d.s,
        height: 0.09 * d.s,
      ),
      d.fill(const Color(0xFF3F9142)),
    );
    c.restore();
  }
  for (final x in [0.30, 0.62]) {
    d.dot(x, 0.765, 0.022, const Color(0xFFFFA000));
    d.dot(x, 0.765, 0.009, const Color(0xFFE65100));
  }
}

// --------------------------------------------------------------- Vitthal --

void _vitthal(_Pen d) {
  final c = d.c;
  const skin = Color(0xFF2A3570); // सावळा
  final rim = _light(skin, 0.3);
  const pitambar = Color(0xFFF2B705);

  // A soft golden aura, so his dark form stands out.
  final aura = d.oval(0.5, 0.42, 0.78, 0.86);
  c.drawOval(
    aura,
    d.shade(aura, [
      const Color(0xCCFFE9A8),
      const Color(0x55FFC94A),
      const Color(0x00FFC94A),
    ]),
  );

  // The brick he stands on.
  c.drawRect(
    Rect.fromLTRB(0.31 * d.s, 0.87 * d.s, 0.69 * d.s, 0.96 * d.s),
    d.fill(const Color(0xFFB5482A)),
  );
  c.drawLine(
    d.p(0.31, 0.915),
    d.p(0.69, 0.915),
    d.line(const Color(0xFF7A2E18), 0.005),
  );
  c.drawLine(
    d.p(0.5, 0.87),
    d.p(0.5, 0.915),
    d.line(const Color(0xFF7A2E18), 0.005),
  );

  // Feet and legs.
  for (final x in [0.44, 0.56]) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        d.oval(x, 0.78, 0.075, 0.2),
        Radius.circular(0.03 * d.s),
      ),
      d.fill(skin),
    );
    c.drawOval(
      d.oval(x + (x < 0.5 ? -0.012 : 0.012), 0.865, 0.1, 0.04),
      d.fill(skin),
    );
  }

  // Arms on the waist.
  for (final m in [1.0, -1.0]) {
    double x(double v) => 0.5 + m * (v - 0.5);
    final arm = Path()
      ..moveTo(x(0.41) * d.s, 0.37 * d.s)
      ..quadraticBezierTo(x(0.28) * d.s, 0.42 * d.s, x(0.29) * d.s, 0.48 * d.s)
      ..quadraticBezierTo(
        x(0.31) * d.s,
        0.55 * d.s,
        x(0.40) * d.s,
        0.565 * d.s,
      );
    c.drawPath(arm, d.line(rim, 0.075));
    c.drawPath(arm, d.line(skin, 0.06));
    d.dot(x(0.30), 0.44, 0.022, d.gold); // armlet
    d.dot(x(0.395), 0.565, 0.018, d.gold); // bangle
  }

  // Body.
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(0.40 * d.s, 0.33 * d.s, 0.60 * d.s, 0.60 * d.s),
      Radius.circular(0.05 * d.s),
    ),
    d.fill(skin),
  );

  // Pitambar, with folds and a red sash.
  final dhoti = d.path([
    [0.385, 0.55],
    [0.615, 0.55],
    [0.65, 0.78],
    [0.35, 0.78],
  ]);
  c.drawPath(dhoti, d.fill(pitambar));
  for (final x in [0.45, 0.5, 0.55]) {
    c.drawLine(
      d.p(x, 0.58),
      d.p(x + (x - 0.5) * 0.5, 0.77),
      d.line(_dark(pitambar, 0.25), 0.006),
    );
  }
  c.drawLine(d.p(0.385, 0.56), d.p(0.615, 0.56), d.line(_kumkum, 0.022));

  // Tulsi mala and a gold necklace.
  d.beads(0.5, 0.36, 0.08, 0.11, 11, 0.009, const Color(0xFF6FA34A));
  d.beads(0.5, 0.355, 0.065, 0.06, 9, 0.011, d.gold);

  // Head, with fish earrings.
  c.drawRect(
    Rect.fromLTRB(0.465 * d.s, 0.27 * d.s, 0.535 * d.s, 0.34 * d.s),
    d.fill(skin),
  );
  c.drawOval(d.oval(0.5, 0.245, 0.19, 0.19), d.fill(skin));
  for (final x in [0.405, 0.595]) {
    c.drawOval(d.oval(x, 0.29, 0.03, 0.045), d.fill(d.gold));
  }
  for (final x in [0.462, 0.538]) {
    c.drawOval(d.oval(x, 0.245, 0.045, 0.025), d.fill(Colors.white));
    d.dot(x, 0.246, 0.009, _ink);
  }
  // Vaishnav tilak: a U of sandal paste with a red line.
  c.drawPath(
    Path()
      ..moveTo(0.48 * d.s, 0.165 * d.s)
      ..quadraticBezierTo(0.5 * d.s, 0.225 * d.s, 0.52 * d.s, 0.165 * d.s),
    d.line(const Color(0xFFF7E9C7), 0.01),
  );
  c.drawLine(d.p(0.5, 0.175), d.p(0.5, 0.205), d.line(_kumkum, 0.008));
  c.drawArc(
    d.oval(0.5, 0.285, 0.05, 0.025),
    0.2,
    math.pi - 0.4,
    false,
    d.line(const Color(0xFFE57373), 0.008),
  );

  // His tall crown, slightly flared, banded in gold.
  final crown = Path()
    ..moveTo(0.43 * d.s, 0.17 * d.s)
    ..lineTo(0.415 * d.s, 0.04 * d.s)
    ..quadraticBezierTo(0.5 * d.s, 0.0, 0.585 * d.s, 0.04 * d.s)
    ..lineTo(0.57 * d.s, 0.17 * d.s)
    ..close();
  c.drawPath(crown, d.fill(d.gold));
  c.drawPath(crown, d.line(_dark(d.gold, 0.35), 0.006));
  for (final y in [0.065, 0.115, 0.16]) {
    c.drawLine(
      d.p(0.425, y),
      d.p(0.575, y),
      d.line(_dark(d.gold, 0.35), 0.007),
    );
  }
  d.dot(0.5, 0.09, 0.016, _kumkum);
}

// ----------------------------------------------------------------- Datta --

void _datta(_Pen d) {
  final c = d.c;

  // A sun of grace behind.
  for (var i = 0; i < 16; i++) {
    final t = i * math.pi / 8;
    c.drawLine(
      d.p(0.5 + 0.30 * math.cos(t), 0.44 + 0.30 * math.sin(t)),
      d.p(0.5 + 0.40 * math.cos(t), 0.44 + 0.40 * math.sin(t)),
      d.line(d.gold.withValues(alpha: 0.5), 0.01),
    );
  }

  // A lotus to stand them on.
  d.lotus(0.5, 0.93, 0.95, const Color(0xFFF7A8B8), const Color(0xFFD9607A));
  c.drawOval(d.oval(0.5, 0.83, 0.70, 0.12), d.fill(const Color(0xFFF7D774)));

  // The padukas: brass soles shaped like a foot, wide at the toes and
  // narrow at the heel, each with its knob for the big toe.
  const brass = Color(0xFFE0A93B);
  for (final m in [-1.0, 1.0]) {
    c.save();
    c.translate((0.5 + m * 0.12) * d.s, 0.56 * d.s);
    c.rotate(m * 0.06);
    final w = d.s, h = d.s;
    final sole = Path()
      ..moveTo(0, -0.21 * h)
      ..cubicTo(0.10 * w, -0.21 * h, 0.11 * w, -0.08 * h, 0.085 * w, 0.02 * h)
      ..cubicTo(0.07 * w, 0.10 * h, 0.075 * w, 0.21 * h, 0, 0.21 * h)
      ..cubicTo(-0.075 * w, 0.21 * h, -0.07 * w, 0.10 * h, -0.085 * w, 0.02 * h)
      ..cubicTo(-0.11 * w, -0.08 * h, -0.10 * w, -0.21 * h, 0, -0.21 * h)
      ..close();
    // A thick edge, so they read as raised sandals.
    c.save();
    c.translate(0, 0.018 * h);
    c.drawPath(sole, d.fill(_dark(brass, 0.45)));
    c.restore();
    final r = Rect.fromCenter(
      center: Offset.zero,
      width: 0.22 * w,
      height: 0.42 * h,
    );
    c.drawPath(
      sole,
      Paint()
        ..shader = LinearGradient(
          colors: [_light(brass, 0.35), brass, _dark(brass, 0.15)],
        ).createShader(r),
    );
    c.drawPath(sole, d.line(_dark(brass, 0.4), 0.007));
    // Toe knob, between the first two toes.
    c.drawCircle(
      Offset(m * -0.02 * w, -0.12 * h),
      0.026 * w,
      d.fill(_dark(brass, 0.35)),
    );
    c.drawCircle(
      Offset(m * -0.02 * w, -0.125 * h),
      0.02 * w,
      d.fill(_light(brass, 0.4)),
    );
    // A marigold offered on each, and a line of kumkum.
    c.drawLine(
      Offset(0, -0.02 * h),
      Offset(0, 0.04 * h),
      d.line(_kumkum, 0.01),
    );
    for (var i = 0; i < 8; i++) {
      final t = i * math.pi / 4;
      c.drawCircle(
        Offset(0.022 * w * math.cos(t), 0.12 * h + 0.022 * w * math.sin(t)),
        0.017 * w,
        d.fill(const Color(0xFFFF9800)),
      );
    }
    c.drawCircle(
      Offset(0, 0.12 * h),
      0.015 * w,
      d.fill(const Color(0xFFE65100)),
    );
    c.restore();
  }

  // Tulsi between them.
  for (final (x, y) in [(0.5, 0.47), (0.485, 0.51), (0.515, 0.51)]) {
    c.drawOval(d.oval(x, y, 0.025, 0.045), d.fill(const Color(0xFF4C8C3A)));
  }
}

// ------------------------------------------------------------------ Devi --

void _devi(_Pen d) {
  final c = d.c;
  const skin = Color(0xFFE3A06A);
  const saree = Color(0xFF1F7A3A);
  final border = d.gold;

  // Pallu behind the head, gold-bordered.
  c.drawOval(d.oval(0.5, 0.50, 0.66, 0.78), d.fill(saree));
  c.drawOval(d.oval(0.5, 0.50, 0.66, 0.78), d.line(border, 0.02));

  // Shoulders, saree and a gold thushi.
  c.drawOval(d.oval(0.5, 1.02, 0.84, 0.46), d.fill(saree));
  c.drawLine(d.p(0.28, 0.86), d.p(0.62, 1.0), d.line(border, 0.02));
  c.drawRect(
    Rect.fromLTRB(0.45 * d.s, 0.58 * d.s, 0.55 * d.s, 0.74 * d.s),
    d.fill(_dark(skin, 0.1)),
  );
  for (var row = 0; row < 3; row++) {
    d.beads(
      0.5,
      0.71 + row * 0.02,
      0.13 - row * 0.01,
      0.05,
      11 - row * 2,
      0.011,
      border,
    );
  }

  // Ears with jhumkas, then the face.
  for (final x in [0.345, 0.655]) {
    c.drawOval(d.oval(x, 0.46, 0.05, 0.08), d.fill(_dark(skin, 0.08)));
    c.drawArc(
      d.oval(x, 0.535, 0.05, 0.05),
      math.pi,
      math.pi,
      true,
      d.fill(border),
    );
    d.dot(x, 0.565, 0.008, border);
  }
  c.drawOval(d.oval(0.5, 0.45, 0.30, 0.36), d.fill(skin));

  // Hair parted under the crown.
  c.drawArc(
    d.oval(0.5, 0.40, 0.32, 0.26),
    math.pi,
    math.pi,
    true,
    d.fill(_ink),
  );

  // Crown with three peaks and gems.
  final crown = d.path([
    [0.33, 0.33],
    [0.35, 0.22],
    [0.40, 0.25],
    [0.44, 0.14],
    [0.5, 0.06],
    [0.56, 0.14],
    [0.60, 0.25],
    [0.65, 0.22],
    [0.67, 0.33],
  ]);
  c.drawPath(crown, d.fill(border));
  c.drawPath(crown, d.line(_dark(border, 0.35), 0.008));
  d.dot(0.5, 0.21, 0.025, _kumkum);
  d.dot(0.405, 0.28, 0.013, const Color(0xFF2E7D32));
  d.dot(0.595, 0.28, 0.013, const Color(0xFF2E7D32));

  // Big kumkum, brows and wide eyes lined with kajal.
  c.drawOval(d.oval(0.5, 0.365, 0.03, 0.05), d.fill(_kumkum));
  for (final m in [-1.0, 1.0]) {
    final x = 0.5 + m * 0.07;
    c.drawArc(
      d.oval(x, 0.41, 0.09, 0.05),
      math.pi * 1.1,
      math.pi * 0.8,
      false,
      d.line(_ink, 0.008),
    );
    final eye = Path()
      ..moveTo((x - 0.045) * d.s, 0.445 * d.s)
      ..quadraticBezierTo(x * d.s, 0.415 * d.s, (x + 0.045) * d.s, 0.445 * d.s)
      ..quadraticBezierTo(x * d.s, 0.468 * d.s, (x - 0.045) * d.s, 0.445 * d.s);
    c.drawPath(eye, d.fill(Colors.white));
    c.drawPath(eye, d.line(_ink, 0.008));
    d.dot(x, 0.443, 0.013, _ink);
  }

  // Nose, nath and lips.
  c.drawLine(d.p(0.5, 0.46), d.p(0.49, 0.51), d.line(_dark(skin, 0.3), 0.007));
  c.drawCircle(d.p(0.535, 0.525), 0.035 * d.s, d.line(border, 0.008));
  d.dot(0.515, 0.555, 0.008, Colors.white);
  d.dot(0.555, 0.553, 0.008, _kumkum);
  c.drawOval(d.oval(0.5, 0.565, 0.07, 0.03), d.fill(const Color(0xFFB3261E)));
}

// --------------------------------------------------------------- Hanuman --

void _hanuman(_Pen d) {
  final c = d.c;

  // Dronagiri hills behind.
  c.drawPath(
    d.path([
      [0.0, 1.0],
      [0.0, 0.80],
      [0.18, 0.66],
      [0.34, 0.76],
      [0.52, 0.60],
      [0.74, 0.74],
      [0.88, 0.66],
      [1.0, 0.72],
      [1.0, 1.0],
    ]),
    d.fill(const Color(0xFF3E6B3A)),
  );
  c.drawPath(
    d.path([
      [0.0, 1.0],
      [0.0, 0.88],
      [0.25, 0.80],
      [0.5, 0.86],
      [0.78, 0.79],
      [1.0, 0.86],
      [1.0, 1.0],
    ]),
    d.fill(const Color(0xFF2C4F2A)),
  );

  // The saffron flag.
  c.drawLine(
    d.p(0.22, 0.90),
    d.p(0.22, 0.10),
    d.line(const Color(0xFF8D5524), 0.014),
  );
  final flag = Path()
    ..moveTo(0.225 * d.s, 0.11 * d.s)
    ..quadraticBezierTo(0.34 * d.s, 0.13 * d.s, 0.46 * d.s, 0.20 * d.s)
    ..quadraticBezierTo(0.34 * d.s, 0.24 * d.s, 0.225 * d.s, 0.30 * d.s)
    ..close();
  c.drawPath(flag, d.fill(const Color(0xFFFF7A1A)));
  d.dot(0.22, 0.095, 0.016, d.gold);

  // The gada: a fluted golden head on a banded shaft.
  final g = d.gold;
  c.drawLine(d.p(0.58, 0.52), d.p(0.70, 0.88), d.line(_dark(g, 0.3), 0.07));
  c.drawLine(d.p(0.58, 0.52), d.p(0.70, 0.88), d.line(g, 0.052));
  for (final t in [0.25, 0.5, 0.75]) {
    final x = 0.58 + 0.12 * t, y = 0.52 + 0.36 * t;
    c.drawCircle(d.p(x, y), 0.032 * d.s, d.fill(_dark(g, 0.2)));
  }
  d.dot(0.705, 0.90, 0.04, _dark(g, 0.1));
  final head = d.oval(0.55, 0.38, 0.34, 0.34);
  c.drawOval(
    head,
    d.shade(head, [
      _light(g, 0.55),
      g,
      _dark(g, 0.35),
    ], center: const Alignment(-0.4, -0.4)),
  );
  for (final dx in [-0.09, 0.0, 0.09]) {
    c.drawArc(
      d.oval(0.55 + dx * 0.4, 0.38, 0.34 - dx.abs() * 1.6, 0.34),
      -math.pi / 2,
      math.pi,
      false,
      d.line(_dark(g, 0.3), 0.006),
    );
  }
  c.drawOval(d.oval(0.55, 0.55, 0.14, 0.05), d.fill(_dark(g, 0.15)));
  c.drawPath(
    d.path([
      [0.53, 0.22],
      [0.55, 0.15],
      [0.57, 0.22],
    ]),
    d.fill(g),
  );
  c.drawCircle(d.p(0.55, 0.38), 0.03 * d.s, d.fill(const Color(0xFFE65100)));
}

// ----------------------------------------------------------------- Surya --

void _surya(_Pen d) {
  final c = d.c;
  final g = d.gold;

  // Rays, long and short.
  for (var i = 0; i < 24; i++) {
    final t = i * math.pi / 12;
    final long = i.isEven;
    final inner = 0.27, outer = long ? 0.46 : 0.38, w = long ? 0.05 : 0.035;
    final ray = Path()
      ..moveTo(
        (0.5 + inner * math.cos(t - w)) * d.s,
        (0.5 + inner * math.sin(t - w)) * d.s,
      )
      ..lineTo(
        (0.5 + outer * math.cos(t)) * d.s,
        (0.5 + outer * math.sin(t)) * d.s,
      )
      ..lineTo(
        (0.5 + inner * math.cos(t + w)) * d.s,
        (0.5 + inner * math.sin(t + w)) * d.s,
      )
      ..close();
    c.drawPath(ray, d.fill(long ? g : const Color(0xFFFF8F00)));
  }

  // The disc.
  final disc = d.oval(0.5, 0.5, 0.56, 0.56);
  c.drawOval(
    disc,
    d.shade(disc, [
      const Color(0xFFFFF3C4),
      g,
      const Color(0xFFF57C00),
    ], center: const Alignment(-0.3, -0.3)),
  );
  c.drawOval(disc, d.line(const Color(0xFFE65100), 0.012));

  // A calm face.
  final ink = const Color(0xFF8A3A00);
  for (final x in [0.43, 0.57]) {
    c.drawArc(
      d.oval(x, 0.47, 0.08, 0.05),
      0.15,
      math.pi - 0.3,
      false,
      d.line(ink, 0.012),
    );
    c.drawArc(
      d.oval(x, 0.43, 0.09, 0.05),
      math.pi * 1.15,
      math.pi * 0.7,
      false,
      d.line(ink, 0.008),
    );
  }
  c.drawLine(d.p(0.5, 0.48), d.p(0.49, 0.54), d.line(ink, 0.009));
  c.drawArc(
    d.oval(0.5, 0.57, 0.1, 0.05),
    0.25,
    math.pi - 0.5,
    false,
    d.line(ink, 0.012),
  );
  d.dot(0.5, 0.40, 0.016, _kumkum);
}
