import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Tap anywhere to count one jap. A mala is 108; each finished mala gives a
/// stronger vibration (FR-3.3). The ring lights one bead per jap.
class JapScreen extends StatelessWidget {
  const JapScreen({super.key, this.standalone = false});

  /// Opened on its own page (from the sadhana tab or home) rather than as a
  /// tab: it has a back button and no navigation bar to keep clear of.
  final bool standalone;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final jap = app.jap;
    return Scaffold(
      backgroundColor: Palette.night,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: Gradients.night),
        child: ListenableBuilder(
          listenable: jap,
          builder: (context, _) => Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: const Key('jap-tap-area'),
              splashColor: Palette.marigold.withValues(alpha: 0.08),
              highlightColor: Colors.transparent,
              onTap: () {
                jap.increment();
                jap.beadInMala == 0
                    ? HapticFeedback.heavyImpact()
                    : HapticFeedback.selectionClick();
              },
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        standalone ? 4 : 24,
                        12,
                        12,
                        0,
                      ),
                      child: Row(
                        children: [
                          if (standalone) const BackButton(color: Colors.white),
                          Expanded(
                            child: Text(
                              app.t('nav.jap'),
                              style: const TextStyle(
                                fontFamily: displayFont,
                                fontSize: 26,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: jap.resetToday,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white70,
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(app.t('jap.reset')),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      // Scales down on short screens instead of overflowing.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _Ring(count: jap.beadInMala),
                            const SizedBox(height: 32),
                            _Pill(
                              icon: Icons.brightness_7_rounded,
                              text: app.t('jap.malas', count: jap.malas),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              app.t('jap.today', count: jap.today),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (app.strings.has('jap.tap_hint'))
                      Padding(
                        padding: EdgeInsets.only(bottom: standalone ? 32 : 110),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.touch_app_outlined,
                              color: Colors.white38,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              app.t('jap.tap_hint'),
                              style: const TextStyle(color: Colors.white38),
                            ),
                          ],
                        ),
                      )
                    else
                      SizedBox(height: standalone ? 32 : 110),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The mala ring with a soft glow and the count in the middle.
class _Ring extends StatelessWidget {
  const _Ring({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Container(
        width: 200,
        height: 200,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              Palette.saffron.withValues(alpha: 0.35),
              Palette.maroon.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
      const Mandala(size: 210, opacity: 0.08),
      BeadRing(count: count, size: 290),
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, a) => ScaleTransition(
              scale: Tween(begin: 0.7, end: 1.0).animate(a),
              child: FadeTransition(opacity: a, child: child),
            ),
            child: Text(
              '$count',
              key: ValueKey(count),
              style: const TextStyle(
                fontFamily: displayFont,
                fontSize: 76,
                height: 1.1,
                color: Colors.white,
              ),
            ),
          ),
          const Text(
            '/ 108',
            style: TextStyle(color: Colors.white54, fontSize: 16),
          ),
        ],
      ),
    ],
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    decoration: BoxDecoration(
      color: Palette.marigold.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Palette.marigold.withValues(alpha: 0.4)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: Palette.marigold),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            color: Palette.marigold,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ],
    ),
  );
}
