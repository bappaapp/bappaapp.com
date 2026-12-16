import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// The canvas behind every page: warm cream with soft glows of saffron,
/// marigold and kumkum that drift slowly, like light from a diya.
///
/// The glows are radial gradients, not a blur filter, so the browser does
/// not redraw a full-screen blur on every frame.
class AuroraBackdrop extends StatefulWidget {
  const AuroraBackdrop({super.key, required this.child});

  final Widget child;

  /// Off in widget tests (test/flutter_test_config.dart), where an endless
  /// animation would keep pumpAndSettle from settling.
  static bool drifts = true;

  @override
  State<AuroraBackdrop> createState() => _AuroraBackdropState();
}

class _AuroraBackdropState extends State<AuroraBackdrop>
    with SingleTickerProviderStateMixin {
  late final _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void initState() {
    super.initState();
    if (AuroraBackdrop.drifts) _drift.repeat();
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _GlowPainter(still ? kAlwaysCompleteAnimation : _drift),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.drift) : super(repaint: drift);

  final Animation<double> drift;

  static const _base = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFF1E6), Palette.cream, Color(0xFFFFF6EC)],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = _base.createShader(rect));

    final t = drift.value * 2 * math.pi;
    final unit = math.max(size.width, 360.0);
    void glow(Color color, double alpha, double r, double dx, double dy) {
      final c = Offset(size.width * dx, size.height * dy);
      final radius = unit * r;
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: alpha * 0.45),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.45, 1],
          ).createShader(Rect.fromCircle(center: c, radius: radius)),
      );
    }

    // Saffron, top left; marigold, right; kumkum rose, low.
    glow(
      const Color(0xFFFF8A4C),
      0.38,
      0.75,
      0.12 + 0.07 * math.sin(t),
      0.08 + 0.04 * math.cos(t),
    );
    glow(
      Palette.marigold,
      0.32,
      0.7,
      0.95 + 0.05 * math.cos(t),
      0.38 + 0.06 * math.sin(t),
    );
    glow(
      const Color(0xFFFF6F61),
      0.24,
      0.8,
      0.25 + 0.06 * math.cos(t + 1),
      0.95 + 0.04 * math.sin(t + 2),
    );
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.drift != drift;
}

/// Puts the backdrop behind every page, inside the platform's usual page
/// transition, so each page carries its own canvas as it slides in.
class BackdropPageTransitions extends PageTransitionsBuilder {
  const BackdropPageTransitions(this.inner);

  final PageTransitionsBuilder inner;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => inner.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    AuroraBackdrop(child: child),
  );
}
