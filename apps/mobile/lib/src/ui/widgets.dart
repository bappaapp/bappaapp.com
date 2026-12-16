import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// A lotus mandala: rings of petals around a centre, drawn in thin lines.
/// Used as a quiet decoration behind headers.
/// The BappaApp logo on a white rounded tile, as on the app icon. Looks the
/// same in light and dark mode.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 44, this.glow = true});

  final double size;
  final bool glow;

  static const asset = 'assets/brand/logo.png';

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: Palette.brand.withValues(alpha: 0.35),
                  blurRadius: size * 0.35,
                  offset: Offset(0, size * 0.06),
                ),
              ]
            : null,
      ),
      child: Image.asset(asset, fit: BoxFit.contain, semanticLabel: 'BappaApp'),
    );
  }
}

class Mandala extends StatelessWidget {
  const Mandala({
    super.key,
    this.size = 220,
    this.color = Colors.white,
    this.opacity = 0.16,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _MandalaPainter(color.withValues(alpha: opacity)),
      ),
    ),
  );
}

class _MandalaPainter extends CustomPainter {
  _MandalaPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = r / 110;
    final fill = Paint()..color = color;

    // Rings of petals, outer ones more numerous and offset by half a step.
    for (final (radius, count, length) in [
      (0.86, 24, 0.22),
      (0.62, 16, 0.24),
      (0.38, 8, 0.24),
    ]) {
      for (var i = 0; i < count; i++) {
        final a = 2 * math.pi * (i + (count == 16 ? 0.5 : 0)) / count;
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(a);
        final petal = Path()
          ..moveTo(0, -r * (radius - length))
          ..quadraticBezierTo(
            r * length * 0.42,
            -r * (radius - length / 2),
            0,
            -r * radius,
          )
          ..quadraticBezierTo(
            -r * length * 0.42,
            -r * (radius - length / 2),
            0,
            -r * (radius - length),
          );
        canvas.drawPath(petal, line);
        canvas.restore();
      }
      canvas.drawCircle(c, r * (radius - length), line);
    }
    canvas.drawCircle(c, r * 0.98, line);
    canvas.drawCircle(c, r * 0.92, line);
    // Dots between the two outer rings.
    for (var i = 0; i < 48; i++) {
      final a = 2 * math.pi * i / 48;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * r * 0.95,
        r / 90,
        fill,
      );
    }
    canvas.drawCircle(c, r * 0.06, fill);
  }

  @override
  bool shouldRepaint(_MandalaPainter old) => old.color != color;
}

/// A gradient panel with a mandala in the corner, for screen headers and
/// feature cards.
class GradientPanel extends StatelessWidget {
  const GradientPanel({
    super.key,
    required this.child,
    this.gradient = Gradients.dusk,
    this.radius = const BorderRadius.all(Radius.circular(28)),
    this.padding = const EdgeInsets.all(24),
    this.mandalaSize = 240,
    this.mandalaAlignment = const Alignment(1.35, -1.2),
    this.mandalaOpacity = 0.16,
  });

  final Widget child;
  final Gradient gradient;
  final BorderRadius radius;
  final EdgeInsets padding;
  final double mandalaSize;
  final Alignment mandalaAlignment;
  final double mandalaOpacity;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: gradient,
      borderRadius: radius,
      boxShadow: [
        BoxShadow(
          color: gradient.colors.last.withValues(alpha: 0.28),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: radius,
      child: Stack(
        children: [
          Positioned.fill(
            child: OverflowBox(
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              alignment: mandalaAlignment,
              child: Mandala(size: mandalaSize, opacity: mandalaOpacity),
            ),
          ),
          Padding(
            padding: padding,
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: Colors.white),
              child: IconTheme.merge(
                data: const IconThemeData(color: Colors.white),
                child: child,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A screen header: gradient with rounded bottom corners under the status bar.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.gradient = Gradients.dusk,
    this.bottom,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Gradient gradient;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return GradientPanel(
      gradient: gradient,
      radius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      padding: EdgeInsets.fromLTRB(
        canPop ? 8 : 24,
        top + 12,
        16,
        bottom == null ? 28 : 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (canPop) const BackButton(color: Colors.white),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          if (subtitle != null)
            Padding(
              padding: EdgeInsets.only(left: canPop ? 16 : 0, top: 4),
              child: Text(
                subtitle!,
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
            ),
          if (bottom != null) ...[const SizedBox(height: 16), bottom!],
        ],
      ),
    );
  }
}

/// Fades and slides [child] in once, a little after the item before it.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    const step = 70;
    final delay = math.min(index, 8) * step;
    final total = 420 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 24),
          child: child,
        ),
      ),
    );
  }
}

/// Shrinks a little while pressed, then runs [onTap].
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) => _set(true),
    onTapUp: (_) => _set(false),
    onTapCancel: () => _set(false),
    onTap: widget.onTap,
    child: AnimatedScale(
      scale: _down ? 0.96 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}

/// A rounded square with a gradient and a white icon or glyph.
class GradientBadge extends StatelessWidget {
  const GradientBadge({
    super.key,
    this.icon,
    this.glyph,
    this.gradient = Gradients.sunrise,
    this.size = 48,
  });

  final IconData? icon;
  final String? glyph;
  final Gradient gradient;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      gradient: gradient,
      borderRadius: BorderRadius.circular(size * 0.32),
    ),
    child: glyph != null
        ? Text(
            glyph!,
            style: TextStyle(
              fontFamily: displayFont,
              color: Colors.white,
              fontSize: size * 0.48,
              height: 1.1,
            ),
          )
        : Icon(icon, color: Colors.white, size: size * 0.5),
  );
}

/// A section title with an optional action on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.action,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(20, 24, 12, 10),
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      children: [
        Container(
          width: 4,
          height: 20,
          margin: const EdgeInsets.only(right: 10),
          decoration: BoxDecoration(
            gradient: Gradients.sunrise,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ],
    ),
  );
}

/// A ring of 108 beads, lit up to [count], as on a jap mala.
class BeadRing extends StatelessWidget {
  const BeadRing({
    super.key,
    required this.count,
    this.total = 108,
    this.size = 280,
    this.dark = true,
  });

  final int count;
  final int total;
  final double size;
  final bool dark;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _BeadPainter(count, total, dark)),
  );
}

class _BeadPainter extends CustomPainter {
  _BeadPainter(this.count, this.total, this.dark);

  final int count, total;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - size.shortestSide * 0.03;
    final bead = size.shortestSide * 0.011;
    final off = Paint()
      ..color = (dark ? Colors.white : Palette.ink).withValues(alpha: 0.14);
    final on = Paint()..color = Palette.marigold;
    final glow = Paint()
      ..color = Palette.marigold.withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    for (var i = 0; i < total; i++) {
      final a = -math.pi / 2 + 2 * math.pi * i / total;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      if (i < count) {
        canvas.drawCircle(p, bead * 1.6, glow);
        canvas.drawCircle(p, bead, on);
      } else {
        canvas.drawCircle(p, bead, off);
      }
    }
    // The guru bead at the top, larger, marks where a mala starts.
    final top = c + Offset(0, -r);
    canvas.drawCircle(top, bead * 2.2, Paint()..color = Palette.kumkum);
    canvas.drawCircle(top, bead * 1.1, Paint()..color = Palette.marigold);
  }

  @override
  bool shouldRepaint(_BeadPainter old) =>
      old.count != count || old.dark != dark;
}

/// A round avatar in a glowing saffron ring: the person's initial on the
/// brand gradient, or a person icon before they log in.
class RingAvatar extends StatelessWidget {
  const RingAvatar({super.key, this.name = '', this.size = 96});

  /// The name or email the initial comes from; empty shows an icon.
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? null
        : name.trim().characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.05),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const SweepGradient(
          colors: [
            Palette.marigold,
            Palette.brand,
            Palette.kumkum,
            Color(0xFFFF8A4C),
            Palette.marigold,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Palette.brand.withValues(alpha: 0.35),
            blurRadius: size * 0.3,
          ),
        ],
      ),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: Gradients.sunrise,
          border: Border.all(color: Colors.white, width: size * 0.04),
        ),
        child: initial == null
            ? Icon(Icons.person_rounded, color: Colors.white, size: size * 0.5)
            : Text(
                initial,
                style: TextStyle(
                  fontSize: size * 0.4,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1,
                ),
              ),
      ),
    );
  }
}
