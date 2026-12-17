import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'sadhana_kit.dart';

enum Breath { inhale, hold, exhale }

/// One step of a breath: in, held or out, for some seconds, with what to
/// do (such as "breathe in through the left nostril").
class BreathStep {
  const BreathStep(this.breath, this.seconds, this.cueKey);

  final Breath breath;
  final int seconds;
  final String cueKey;
}

/// A pranayam: its name and description keys and one round of breath.
class PranayamPattern {
  const PranayamPattern(this.key, this.steps);

  final String key;
  final List<BreathStep> steps;

  int get roundSeconds => steps.fold(0, (a, s) => a + s.seconds);

  /// "4 · 6" or "4 · 4 · 4 · 4": the rhythm of one round.
  String get rhythm => steps.map((s) => s.seconds).join(' · ');

  static const all = [
    PranayamPattern('deergha', [
      BreathStep(Breath.inhale, 4, 'pranayam.cue.in'),
      BreathStep(Breath.exhale, 6, 'pranayam.cue.out'),
    ]),
    PranayamPattern('anulom', [
      BreathStep(Breath.inhale, 4, 'pranayam.cue.in_left'),
      BreathStep(Breath.exhale, 6, 'pranayam.cue.out_right'),
      BreathStep(Breath.inhale, 4, 'pranayam.cue.in_right'),
      BreathStep(Breath.exhale, 6, 'pranayam.cue.out_left'),
    ]),
    PranayamPattern('bhramari', [
      BreathStep(Breath.inhale, 4, 'pranayam.cue.in'),
      BreathStep(Breath.exhale, 8, 'pranayam.cue.hum'),
    ]),
    PranayamPattern('sama', [
      BreathStep(Breath.inhale, 4, 'pranayam.cue.in'),
      BreathStep(Breath.hold, 4, 'pranayam.cue.hold'),
      BreathStep(Breath.exhale, 4, 'pranayam.cue.out'),
      BreathStep(Breath.hold, 4, 'pranayam.cue.hold'),
    ]),
  ];
}

/// Where a session is at [seconds] in: the step, how far through it (0..1)
/// and which round.
({int step, double t, int round}) breathAt(PranayamPattern p, double seconds) {
  final round = seconds ~/ p.roundSeconds;
  var rest = seconds - round * p.roundSeconds;
  for (var i = 0; i < p.steps.length; i++) {
    final len = p.steps[i].seconds;
    if (rest < len) return (step: i, t: rest / len, round: round);
    rest -= len;
  }
  return (step: p.steps.length - 1, t: 1, round: round);
}

/// A guided pranayam: a circle that grows as you breathe in, rests while
/// you hold and shrinks as you breathe out, with what to do in words.
class PranayamScreen extends StatefulWidget {
  const PranayamScreen({super.key});

  static const choices = [3, 5, 10];

  @override
  State<PranayamScreen> createState() => _PranayamScreenState();
}

class _PranayamScreenState extends State<PranayamScreen>
    with SingleTickerProviderStateMixin {
  PranayamPattern _pattern = PranayamPattern.all.first;
  int _minutes = 5;
  bool _running = false, _done = false;
  int _lastStep = -1;
  late final AnimationController _clock = AnimationController(vsync: this)
    ..addListener(_onTick)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });

  /// Whole rounds that fill about the minutes picked.
  int get _rounds =>
      (_minutes * 60 / _pattern.roundSeconds).ceil().clamp(1, 1000);

  int get _total => _rounds * _pattern.roundSeconds;

  double get _seconds => _clock.value * _total;

  @override
  void dispose() {
    Bell.keepAwake(false);
    _clock.dispose();
    super.dispose();
  }

  void _onTick() {
    final at = breathAt(_pattern, _seconds);
    final index = at.round * _pattern.steps.length + at.step;
    if (index != _lastStep) {
      _lastStep = index;
      if (index > 0) HapticFeedback.selectionClick();
    }
  }

  void _start() {
    setState(() {
      _running = true;
      _done = false;
      _lastStep = -1;
    });
    Bell.ring();
    Bell.keepAwake(true);
    _clock
      ..duration = Duration(seconds: _total)
      ..forward(from: 0);
  }

  void _toggle() {
    if (_done) return;
    setState(() {
      _clock.isAnimating ? _clock.stop() : _clock.forward();
    });
  }

  void _finish() {
    setState(() => _done = true);
    Bell.ring();
    Bell.keepAwake(false);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SadhanaPage(
      title: app.t('sadhana.pranayam'),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF123B3A), Color(0xFF0A1A1C)],
      ),
      child: _running ? _session(app) : _setup(app),
    );
  }

  Widget _setup(AppState app) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        for (final p in PranayamPattern.all)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _PatternTile(
              pattern: p,
              selected: p == _pattern,
              onTap: () => setState(() => _pattern = p),
            ),
          ),
        const SizedBox(height: 16),
        ChoiceChips<int>(
          values: PranayamScreen.choices,
          selected: _minutes,
          label: (m) => app.t('sadhana.minutes', count: m),
          onSelected: (m) => setState(() => _minutes = m),
        ),
        const SizedBox(height: 28),
        Center(
          child: StartButton(label: app.t('sadhana.start'), onPressed: _start),
        ),
        const SizedBox(height: 20),
        Text(
          app.t('pranayam.caution'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white38, fontSize: 13),
        ),
      ],
    );
  }

  Widget _session(AppState app) {
    return GestureDetector(
      key: const Key('pranayam-session'),
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: AnimatedBuilder(
        animation: _clock,
        builder: (context, _) {
          final at = breathAt(_pattern, _seconds);
          final step = _pattern.steps[at.step];
          final eased = Curves.easeInOut.transform(at.t);
          final scale = switch (step.breath) {
            Breath.inhale => 0.45 + 0.55 * eased,
            Breath.exhale => 1.0 - 0.55 * eased,
            // Held full after breathing in, empty after breathing out.
            Breath.hold =>
              at.step > 0 && _pattern.steps[at.step - 1].breath == Breath.inhale
                  ? 1.0
                  : 0.45,
          };
          final stepLeft = (step.seconds * (1 - at.t)).ceil();
          final paused = !_clock.isAnimating && !_done;
          return Column(
            children: [
              const SizedBox(height: 8),
              Text(
                app.t('pranayam.${_pattern.key}'),
                style: const TextStyle(color: Colors.white70, fontSize: 16),
              ),
              Expanded(
                child: Center(
                  child: SizedBox.square(
                    dimension: 280,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 280,
                          height: 280,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                              width: 2,
                            ),
                          ),
                        ),
                        Transform.scale(
                          scale: _done ? 0.7 : scale,
                          child: Container(
                            width: 280,
                            height: 280,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  const Color(0xFF7FE3D2)
                                      .withValues(alpha: 0.9),
                                  const Color(0xFF26A69A)
                                      .withValues(alpha: 0.55),
                                  const Color(0xFF26A69A)
                                      .withValues(alpha: 0.05),
                                ],
                                stops: const [0, 0.7, 1],
                              ),
                            ),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _done
                                  ? app.t('pranayam.done')
                                  : app.t(step.cueKey),
                              key: const Key('pranayam-cue'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: displayFont,
                                fontSize: 24,
                                color: Colors.white,
                                height: 1.3,
                              ),
                            ),
                            if (!_done)
                              Text(
                                '$stepLeft',
                                style: const TextStyle(
                                  fontFamily: displayFont,
                                  fontSize: 44,
                                  color: Colors.white,
                                ),
                              ),
                            if (paused)
                              Text(
                                app.t('sadhana.paused'),
                                style: const TextStyle(color: Colors.white70),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: _done
                    ? StartButton(
                        label: app.t('sadhana.again'),
                        onPressed: () => setState(() => _running = false),
                      )
                    : Column(
                        children: [
                          Text(
                            app.t(
                              'pranayam.round',
                              vars: {'n': '${at.round + 1}', 'of': '$_rounds'},
                            ),
                            style: const TextStyle(
                              color: Palette.marigold,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${mmss(_total - _seconds.floor())} · '
                            '${app.t('sadhana.tap_pause')}',
                            style: const TextStyle(color: Colors.white38),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PatternTile extends StatelessWidget {
  const _PatternTile({
    required this.pattern,
    required this.selected,
    required this.onTap,
  });

  final PranayamPattern pattern;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        key: Key('pranayam-${pattern.key}'),
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: selected ? 0.14 : 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? const Color(0xFF7FE3D2)
                : Colors.white.withValues(alpha: 0.1),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.t('pranayam.${pattern.key}'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    app.t('pranayam.${pattern.key}.desc'),
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 13.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              pattern.rhythm,
              style: const TextStyle(
                color: Color(0xFF7FE3D2),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
