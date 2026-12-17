import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/dates.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'sadhana_kit.dart';

/// Minutes of dhyan done today, kept on the phone.
int dhyanMinutesToday(AppState app) {
  final raw = app.prefs.getString('dhyan.today') ?? '';
  final parts = raw.split('|');
  if (parts.length != 2 || parts[0] != isoDate(DateTime.now())) return 0;
  return int.tryParse(parts[1]) ?? 0;
}

Future<void> _addDhyanMinutes(AppState app, int minutes) => app.prefs.setString(
  'dhyan.today',
  '${isoDate(DateTime.now())}|${dhyanMinutesToday(app) + minutes}',
);

/// A meditation timer: pick the minutes, a bell starts it and a bell ends
/// it. The screen stays dark and still; a tap pauses.
class DhyanScreen extends StatefulWidget {
  const DhyanScreen({super.key});

  static const choices = [5, 10, 15, 20, 30];

  @override
  State<DhyanScreen> createState() => _DhyanScreenState();
}

class _DhyanScreenState extends State<DhyanScreen>
    with SingleTickerProviderStateMixin {
  int _minutes = 10;
  bool _running = false, _done = false;
  late final AnimationController _clock = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });

  late AppState _app;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.read(context);
  }

  int get _elapsedSeconds =>
      (_clock.value * _minutes * 60 + 1e-6).floor().clamp(0, _minutes * 60);

  @override
  void dispose() {
    if (_running && !_done) {
      // Leaving early still counts the whole minutes sat.
      final sat = _elapsedSeconds ~/ 60;
      if (sat > 0) _addDhyanMinutes(_app, sat);
    }
    Bell.keepAwake(false);
    _clock.dispose();
    super.dispose();
  }

  void _start() {
    setState(() {
      _running = true;
      _done = false;
    });
    Bell.ring();
    Bell.keepAwake(true);
    _clock
      ..duration = Duration(minutes: _minutes)
      ..forward(from: 0);
  }

  void _toggle() {
    if (_done) return;
    setState(() {
      _clock.isAnimating ? _clock.stop() : _clock.forward();
    });
  }

  Future<void> _finish() async {
    setState(() => _done = true);
    Bell.ring();
    Bell.keepAwake(false);
    await _addDhyanMinutes(_app, _minutes);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SadhanaPage(
      title: app.t('sadhana.dhyan'),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1B2140), Color(0xFF0C0F1E)],
      ),
      child: _running ? _session(app) : _setup(app),
    );
  }

  Widget _setup(AppState app) {
    final today = dhyanMinutesToday(app);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Mandala(size: 160, color: Palette.marigold, opacity: 0.5),
            const SizedBox(height: 24),
            Text(
              app.t('dhyan.intro'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            ChoiceChips<int>(
              values: DhyanScreen.choices,
              selected: _minutes,
              label: (m) => app.t('sadhana.minutes', count: m),
              onSelected: (m) => setState(() => _minutes = m),
            ),
            const SizedBox(height: 32),
            StartButton(label: app.t('sadhana.start'), onPressed: _start),
            if (today > 0) ...[
              const SizedBox(height: 20),
              Text(
                app.t('dhyan.today', count: today),
                style: const TextStyle(color: Palette.marigold),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _session(AppState app) {
    return GestureDetector(
      key: const Key('dhyan-session'),
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: AnimatedBuilder(
        animation: _clock,
        builder: (context, _) {
          final left = _minutes * 60 - _elapsedSeconds;
          final paused = !_clock.isAnimating && !_done;
          return Column(
            children: [
              Expanded(
                child: Center(
                  child: SizedBox.square(
                    dimension: 260,
                    child: CustomPaint(
                      painter: _Arc(progress: _clock.value),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _done ? app.t('dhyan.done') : mmss(left),
                              key: const Key('dhyan-time'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: displayFont,
                                fontSize: _done ? 30 : 56,
                                color: Colors.white,
                              ),
                            ),
                            if (paused)
                              Text(
                                app.t('sadhana.paused'),
                                style: const TextStyle(color: Colors.white54),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: _done
                    ? Column(
                        children: [
                          Text(
                            app.t('dhyan.today', count: dhyanMinutesToday(app)),
                            style: const TextStyle(color: Palette.marigold),
                          ),
                          const SizedBox(height: 16),
                          StartButton(
                            label: app.t('sadhana.again'),
                            onPressed: () => setState(() => _running = false),
                          ),
                        ],
                      )
                    : Text(
                        app.t('sadhana.tap_pause'),
                        style: const TextStyle(color: Colors.white38),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A thin ring that fills clockwise as the time passes.
class _Arc extends CustomPainter {
  _Arc({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawArc(rect.deflate(8), 0, math.pi * 2, false, track);
    final arc = Paint()
      ..shader = const SweepGradient(
        colors: [Palette.marigold, Palette.brand, Palette.marigold],
        transform: GradientRotation(-math.pi / 2),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 6;
    canvas.drawArc(
      rect.deflate(8),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_Arc old) => old.progress != progress;
}
