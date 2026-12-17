import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/theme.dart';
import 'pranayam_screen.dart' show Breath;
import 'sadhana_kit.dart';

/// One of the twelve positions: the asana, its mantra (kept in Sanskrit)
/// and the breath that goes with it.
class SuryaStep {
  const SuryaStep(this.asana, this.mantra, this.breath);

  final String asana;
  final String mantra;
  final Breath breath;

  static const all = [
    SuryaStep('pranamasana', 'ॐ मित्राय नमः', Breath.exhale),
    SuryaStep('hasta_uttanasana', 'ॐ रवये नमः', Breath.inhale),
    SuryaStep('padahastasana', 'ॐ सूर्याय नमः', Breath.exhale),
    SuryaStep('ashwa_sanchalanasana', 'ॐ भानवे नमः', Breath.inhale),
    SuryaStep('dandasana', 'ॐ खगाय नमः', Breath.hold),
    SuryaStep('ashtanga_namaskara', 'ॐ पूष्णे नमः', Breath.exhale),
    SuryaStep('bhujangasana', 'ॐ हिरण्यगर्भाय नमः', Breath.inhale),
    SuryaStep('parvatasana', 'ॐ मरीचये नमः', Breath.exhale),
    SuryaStep('ashwa_sanchalanasana', 'ॐ आदित्याय नमः', Breath.inhale),
    SuryaStep('padahastasana', 'ॐ सवित्रे नमः', Breath.exhale),
    SuryaStep('hasta_uttanasana', 'ॐ अर्काय नमः', Breath.inhale),
    SuryaStep('pranamasana', 'ॐ भास्कराय नमः', Breath.exhale),
  ];
}

/// Surya namaskar, step by step: the twelve positions round a sun, each
/// with its mantra and breath. It moves on by itself at an easy pace, or
/// by hand, and counts the rounds.
class SuryaNamaskarScreen extends StatefulWidget {
  const SuryaNamaskarScreen({super.key});

  static const roundChoices = [1, 3, 6, 12];

  /// Seconds on each position when it moves on by itself.
  static const pace = 5;

  @override
  State<SuryaNamaskarScreen> createState() => _SuryaNamaskarScreenState();
}

class _SuryaNamaskarScreenState extends State<SuryaNamaskarScreen>
    with SingleTickerProviderStateMixin {
  int _rounds = 3, _round = 0, _step = 0;
  bool _running = false, _done = false, _auto = true;
  late final AnimationController _timer =
      AnimationController(
        vsync: this,
        duration: const Duration(seconds: SuryaNamaskarScreen.pace),
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed && _auto) _next();
      });

  @override
  void dispose() {
    Bell.keepAwake(false);
    _timer.dispose();
    super.dispose();
  }

  void _start() {
    setState(() {
      _running = true;
      _done = false;
      _round = 0;
      _step = 0;
    });
    Bell.ring();
    Bell.keepAwake(true);
    if (_auto) _timer.forward(from: 0);
  }

  void _next() {
    if (_done) return;
    if (_step < 11) {
      setState(() => _step++);
      HapticFeedback.selectionClick();
    } else if (_round + 1 < _rounds) {
      setState(() {
        _round++;
        _step = 0;
      });
      HapticFeedback.heavyImpact();
    } else {
      setState(() => _done = true);
      _timer.stop();
      Bell.ring();
      Bell.keepAwake(false);
      return;
    }
    if (_auto) _timer.forward(from: 0);
  }

  void _previous() {
    if (_done) return;
    setState(() {
      if (_step > 0) {
        _step--;
      } else if (_round > 0) {
        _round--;
        _step = 11;
      }
    });
    if (_auto) _timer.forward(from: 0);
  }

  void _toggleAuto() {
    setState(() => _auto = !_auto);
    _auto ? _timer.forward(from: 0) : _timer.stop();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SadhanaPage(
      title: app.t('sadhana.surya'),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7A2E0B), Color(0xFF2A1208), Palette.night],
      ),
      child: _running ? _session(app) : _setup(app),
    );
  }

  Widget _setup(AppState app) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const _SunDial(step: -1, size: 220),
            const SizedBox(height: 24),
            Text(
              app.t('surya.intro'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              app.t('surya.rounds'),
              style: const TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 10),
            ChoiceChips<int>(
              values: SuryaNamaskarScreen.roundChoices,
              selected: _rounds,
              label: (n) => '$n',
              onSelected: (n) => setState(() => _rounds = n),
            ),
            const SizedBox(height: 32),
            StartButton(label: app.t('sadhana.start'), onPressed: _start),
          ],
        ),
      ),
    );
  }

  Widget _session(AppState app) {
    final step = SuryaStep.all[_step];
    final breathKey = switch (step.breath) {
      Breath.inhale => 'pranayam.cue.in',
      Breath.exhale => 'pranayam.cue.out',
      Breath.hold => 'pranayam.cue.hold',
    };
    return GestureDetector(
      key: const Key('surya-session'),
      behavior: HitTestBehavior.opaque,
      onTap: _next,
      child: Column(
        children: [
          const SizedBox(height: 4),
          Text(
            _done
                ? app.t('surya.done', count: _rounds)
                : app.t(
                    'surya.round',
                    vars: {'n': '${_round + 1}', 'of': '$_rounds'},
                  ),
            key: const Key('surya-round'),
            style: const TextStyle(
              color: Palette.marigold,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SunDial(
                        step: _done ? 12 : _step,
                        size: 250,
                        center: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _done ? '✓' : '${_step + 1}',
                              style: const TextStyle(
                                fontFamily: displayFont,
                                fontSize: 54,
                                color: Colors.white,
                                height: 1.1,
                              ),
                            ),
                            if (!_done)
                              const Text(
                                '/ 12',
                                style: TextStyle(color: Colors.white),
                              ),
                          ],
                        ),
                      ),
                      if (!_done) ...[
                        const SizedBox(height: 22),
                        Text(
                          step.mantra,
                          key: const Key('surya-mantra'),
                          style: const TextStyle(
                            fontFamily: displayFont,
                            fontSize: 26,
                            color: Palette.marigold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          app.t('surya.asana.${step.asana}'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: 320,
                          child: Text(
                            app.t('surya.asana.${step.asana}.how'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                              height: 1.45,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                          child: Text(
                            app.t(breathKey),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: _done
                ? StartButton(
                    label: app.t('sadhana.again'),
                    onPressed: () => setState(() => _running = false),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filledTonal(
                        key: const Key('surya-previous'),
                        onPressed: _previous,
                        icon: const Icon(Icons.skip_previous_rounded),
                      ),
                      const SizedBox(width: 16),
                      FilledButton.icon(
                        key: const Key('surya-auto'),
                        onPressed: _toggleAuto,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.15),
                          foregroundColor: Colors.white,
                        ),
                        icon: Icon(
                          _auto
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                        label: Text(
                          app.t(_auto ? 'surya.auto_on' : 'surya.auto_off'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      IconButton.filledTonal(
                        key: const Key('surya-next'),
                        onPressed: _next,
                        icon: const Icon(Icons.skip_next_rounded),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// A sun with twelve rays, one per position: done ones glow, the current
/// one is large.
class _SunDial extends StatelessWidget {
  const _SunDial({required this.step, required this.size, this.center});

  /// The current position 0..11; -1 for none, 12 for all done.
  final int step;
  final double size;
  final Widget? center;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _SunPainter(step),
        child: Center(child: center),
      ),
    );
  }
}

class _SunPainter extends CustomPainter {
  _SunPainter(this.step);

  final int step;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(
      c,
      r * 0.42,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFFD36B), Color(0xFFFF8A1F), Color(0xFFE8590C)],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.42)),
    );
    canvas.drawCircle(
      c,
      r * 0.5,
      Paint()
        ..color = const Color(0xFFFFB020).withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.04,
    );
    for (var i = 0; i < 12; i++) {
      final a = -math.pi / 2 + i * math.pi / 6;
      final dir = Offset(math.cos(a), math.sin(a));
      final done = step >= 0 && i < step;
      final now = i == step;
      final paint = Paint()
        ..color = now
            ? const Color(0xFFFFE08A)
            : done
            ? const Color(0xFFFFB020)
            : Colors.white.withValues(alpha: 0.18)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = now ? r * 0.09 : r * 0.05;
      canvas.drawLine(
        c + dir * r * 0.6,
        c + dir * r * (now ? 0.97 : 0.85),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SunPainter old) => old.step != step;
}
