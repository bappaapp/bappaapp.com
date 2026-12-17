import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../ui/theme.dart';
import '../ui/widgets.dart';

/// The temple bell that opens and closes a dhyan or pranayam session
/// (assets/sounds/bell.wav), and a firm buzz with it.
abstract final class Bell {
  /// Off in widget tests, where there is no audio or wakelock plugin.
  static bool enabled = true;
  static AudioPlayer? _player;

  static Future<void> ring() async {
    HapticFeedback.heavyImpact();
    if (!enabled) return;
    try {
      final player = _player ??= AudioPlayer();
      await player.stop();
      await player.play(AssetSource('sounds/bell.wav'));
    } catch (_) {
      // A phone without sound still has the buzz.
    }
  }

  /// Keeps the screen on while a session runs, so a timer is not cut off
  /// by the lock screen.
  static Future<void> keepAwake(bool on) async {
    if (!enabled) return;
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (_) {}
  }
}

/// A sadhana page: a calm dark background, a back button and a title.
class SadhanaPage extends StatelessWidget {
  const SadhanaPage({
    super.key,
    required this.title,
    required this.child,
    this.gradient = Gradients.night,
    this.action,
  });

  final String title;
  final Widget child;
  final Gradient gradient;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.night,
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: gradient),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 12, 0),
                child: Row(
                  children: [
                    const BackButton(color: Colors.white),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontFamily: displayFont,
                          fontSize: 24,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    ?action,
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row of choices such as 3, 5 or 10 minutes, one of them picked.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final v in values)
          Pressable(
            onTap: () => onSelected(v),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: v == selected
                    ? Palette.marigold
                    : Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: v == selected
                      ? Palette.marigold
                      : Colors.white.withValues(alpha: 0.22),
                ),
              ),
              child: Text(
                label(v),
                style: TextStyle(
                  color: v == selected ? Palette.ink : Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The big round start button of a session.
class StartButton extends StatelessWidget {
  const StartButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onPressed,
      child: Container(
        key: const Key('sadhana-start'),
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
        decoration: BoxDecoration(
          gradient: Gradients.sunrise,
          borderRadius: BorderRadius.circular(40),
          boxShadow: [
            BoxShadow(
              color: Palette.brand.withValues(alpha: 0.4),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ),
    );
  }
}

/// "04:59" for a number of seconds.
String mmss(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return '${(s ~/ 60).toString().padLeft(2, '0')}:'
      '${(s % 60).toString().padLeft(2, '0')}';
}
