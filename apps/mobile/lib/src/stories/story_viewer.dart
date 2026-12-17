import 'package:bappa_core/bappa_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../darshan/darshan_art.dart';
import '../env.dart';
import '../ui/art.dart';
import '../ui/share.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../panchang/moon_phase.dart';
import '../panchang/panchang_card.dart';
import 'sant_portrait.dart';
import 'stories_row.dart';

/// Opens the full-screen viewer at [index]; it plays on through the rest.
Future<void> openStories(
  BuildContext context,
  List<DayStory> stories,
  int index,
) => Navigator.of(context).push(
  PageRouteBuilder<void>(
    pageBuilder: (_, _, _) => StoryViewer(stories: stories, initial: index),
    transitionsBuilder: (_, a, _, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(
        scale: Tween(
          begin: 0.94,
          end: 1.0,
        ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: child,
      ),
    ),
  ),
);

/// Plays the day's stories one after another: bars along the top show how
/// far along it is. Tap the right to go on, the left to go back; hold to
/// pause; drag down to close.
class StoryViewer extends StatefulWidget {
  const StoryViewer({super.key, required this.stories, this.initial = 0});

  /// Sends the story image to the share sheet; tests swap it out.
  @visibleForTesting
  static Future<void> Function(
    BuildContext context,
    Uint8List png, {
    required String name,
    required String text,
  })
  share = sharePng;

  final List<DayStory> stories;
  final int initial;

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress;
  late int _index;
  double _drag = 0;

  /// The story being turned into an image to share, drawn out of sight.
  DayStory? _sharing;
  final _shareKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _index = widget.initial.clamp(0, widget.stories.length - 1);
    _progress = AnimationController(vsync: this)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _next();
      });
    WidgetsBinding.instance.addPostFrameCallback((_) => _show(_index));
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  DayStory get _story => widget.stories[_index];

  static Duration _lengthOf(DayStory s) => switch (s.story?.kind) {
    null when s.panchang != null => const Duration(seconds: 10),
    null => const Duration(seconds: 8),
    'abhang' => const Duration(seconds: 12),
    'dinvishesh' => const Duration(seconds: 11),
    'katha' => const Duration(seconds: 14),
    _ => const Duration(seconds: 7),
  };

  void _show(int i) {
    if (!mounted) return;
    setState(() => _index = i);
    AppScope.read(context).markStorySeen(widget.stories[i].id);
    _progress
      ..duration = _lengthOf(widget.stories[i])
      ..forward(from: 0);
  }

  void _next() {
    if (_index + 1 < widget.stories.length) {
      _show(_index + 1);
    } else {
      _close();
    }
  }

  void _previous() => _show(_index > 0 ? _index - 1 : 0);

  void _close() {
    _progress.stop();
    if (mounted) Navigator.of(context).maybePop();
  }

  void _pause() => _progress.stop();

  void _resume() {
    if (mounted && !_progress.isAnimating) _progress.forward();
  }

  /// Draws the story as a 9:16 status image behind the viewer, captures
  /// it and hands it to the share sheet, pausing the story meanwhile.
  Future<void> _share(BuildContext buttonContext) async {
    if (_sharing != null) return;
    final app = AppScope.read(context);
    final story = _story;
    _pause();
    try {
      // The pictures must be in memory before the frame is captured.
      await Future.wait([
        for (final url in artOf(story))
          precacheImage(NetworkImage(url), context, onError: (_, _) {}),
        precacheImage(const AssetImage(BrandMark.asset), context),
      ]).timeout(const Duration(seconds: 8), onTimeout: () => []);
      if (!mounted) return;
      setState(() => _sharing = story);
      await WidgetsBinding.instance.endOfFrame;
      // Let painted pictures and fonts settle into the frame first.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!mounted) return;
      final png = await capturePng(_shareKey, pixelRatio: 3);
      if (!buttonContext.mounted) return;
      final label = app.t(story.labelKey(app));
      await StoryViewer.share(
        buttonContext,
        png,
        name: fileBase('bappaapp', label),
        text: app.t(
          'stories.share_text',
          vars: {'title': label, 'link': 'https://bappaapp.com'},
        ),
      );
    } catch (_) {
      // A share sheet that fails or is dismissed is not worth a message.
    } finally {
      if (mounted) {
        setState(() => _sharing = null);
        _resume();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final story = _story;
    final width = MediaQuery.sizeOf(context).width;
    final sharing = _sharing;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Always here, so adding the card does not rebuild the viewer.
          Positioned(
            left: 0,
            top: 0,
            child: sharing == null
                ? const SizedBox.shrink()
                : RepaintBoundary(
                    key: _shareKey,
                    child: StoryShareCard(story: sharing),
                  ),
          ),
          Positioned.fill(child: _viewer(context, app, story, width)),
        ],
      ),
    );
  }

  Widget _viewer(
    BuildContext context,
    AppState app,
    DayStory story,
    double width,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) => d.localPosition.dx < width / 3 ? _previous() : _next(),
      onLongPressStart: (_) => _pause(),
      onLongPressEnd: (_) => _resume(),
      onVerticalDragStart: (_) => _pause(),
      onVerticalDragUpdate: (d) =>
          setState(() => _drag = (_drag + d.delta.dy).clamp(0, 400)),
      onVerticalDragEnd: (d) {
        if (_drag > 120 || (d.primaryVelocity ?? 0) > 700) {
          _close();
        } else {
          setState(() => _drag = 0);
          _resume();
        }
      },
      child: Transform.translate(
        offset: Offset(0, _drag),
        child: Opacity(
          opacity: 1 - (_drag / 600).clamp(0, 0.5),
          child: DecoratedBox(
            key: ValueKey('story-page-${story.id}'),
            decoration: BoxDecoration(
              gradient: _StoryViewerState.backgroundOf(story),
            ),
            child: _WithScene(
              story: story,
              child: SafeArea(
                child: Column(
                  children: [
                    _Bars(
                      count: widget.stories.length,
                      index: _index,
                      progress: _progress,
                    ),
                    _Header(story: story, onClose: _close),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: KeyedSubtree(
                          key: ValueKey(_index),
                          child: _Content(story: story, app: app),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12, top: 4),
                      child: Builder(
                        builder: (buttonContext) => FilledButton.tonalIcon(
                          key: const Key('story-share'),
                          onPressed: () => _share(buttonContext),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.18,
                            ),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 12,
                            ),
                          ),
                          icon: const Icon(Icons.share_rounded, size: 20),
                          label: Text(
                            app.t('stories.share'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The network pictures [s] shows: its scene, figure and circle.
  static List<String> artOf(DayStory s) {
    final image = s.darshan?.deity.imageUrl ?? s.story?.image;
    return [
      ?sceneOf(s),
      if (image != null) ...[image, faceOf(image)],
    ];
  }

  static Gradient backgroundOf(DayStory s) {
    final d = s.darshan;
    if (d != null) return d.deity.gradient;
    if (s.panchang != null) return panchangGradient;
    return switch (s.story!.kind) {
      'katha' => kathaGradient,
      'dinvishesh' => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF233A6B), Color(0xFF1A1F3D), Color(0xFF120E1C)],
      ),
      'motivation' => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFB4570B), Color(0xFF5A1E08)],
      ),
      'abhang' => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF4A2A1A), Palette.night],
      ),
      _ => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Palette.kumkum, Palette.maroon, Color(0xFF3A120A)],
      ),
    };
  }
}

/// One bar per story: full for those watched, filling for this one.
class _Bars extends StatelessWidget {
  const _Bars({
    required this.count,
    required this.index,
    required this.progress,
  });

  final int count, index;
  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, _) => Row(
          children: [
            for (var i = 0; i < count; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      minHeight: 3,
                      value: i < index
                          ? 1
                          : i == index
                          ? progress.value
                          : 0,
                      color: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.story, required this.onClose});

  final DayStory story;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 4, 0),
      child: Row(
        children: [
          StoryCircle(story: story, seen: true, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              app.t(story.labelKey(app)),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          IconButton(
            key: const Key('story-close'),
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.story, required this.app, this.fit = false});

  final DayStory story;
  final AppState app;

  /// Shrinks to fit a fixed frame instead of scrolling, for the share image.
  final bool fit;

  static const _white = TextStyle(color: Colors.white);

  @override
  Widget build(BuildContext context) {
    final d = story.darshan;
    if (d != null) return _darshan(context, d);
    final p = story.panchang;
    if (p != null) {
      return _scroll([
        MoonPhase(tithi: p.tithi.index, size: 150),
        const SizedBox(height: 10),
        PanchangCard(panchang: p, bare: true),
      ]);
    }
    final s = story.story!;
    if (s.isAbhang) return _abhang(context, s);
    if (s.isDinvishesh) return _dinvishesh(context, s);
    if (s.isKatha) return _katha(context, s);
    return _thought(context, s);
  }

  Widget _scroll(List<Widget> children) {
    final column = Column(mainAxisSize: MainAxisSize.min, children: children);
    if (fit) {
      return Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(width: _shareWidth - 56, child: column),
        ),
      );
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 16, 28, 40),
        child: column,
      ),
    );
  }

  Widget _darshan(BuildContext context, Darshan d) {
    final deity = d.deity;
    final url = deity.imageUrl;
    final halo = DarshanHalo(deity: deity, size: 220);
    return _scroll([
      if (url == null)
        halo
      else
        ArtFigure(
          url: url,
          height: fit ? 250 : 330,
          glow: deity.accent,
          fallback: halo,
        ),
      const SizedBox(height: 20),
      if (d.festival != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            app.t('festival.${d.festival}'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: deity.accent,
              fontWeight: FontWeight.w700,
              fontSize: 15,
              letterSpacing: 0.5,
            ),
          ),
        ),
      Text(
        app.t(deity.nameKey),
        textAlign: TextAlign.center,
        style: _white.copyWith(
          fontFamily: displayFont,
          fontSize: 30,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 14),
      Text(
        deity.mantra,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: deity.accent,
          fontFamily: displayFont,
          fontSize: 22,
          height: 1.5,
        ),
      ),
      const SizedBox(height: 10),
      Text(
        app.t(deity.meaningKey),
        textAlign: TextAlign.center,
        style: _white.copyWith(
          fontSize: 15,
          height: 1.5,
          color: Colors.white.withValues(alpha: 0.85),
        ),
      ),
    ]);
  }

  Widget _dinvishesh(BuildContext context, Story s) {
    final lang = app.lang ?? 'mr';
    final now = DateTime.now();
    return _scroll([
      CalendarLeaf(
        day: now.day,
        month: app.strings.has('month.${now.month}')
            ? app.t('month.${now.month}')
            : '${now.month}',
      ),
      const SizedBox(height: 22),
      if (s.year != null)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Palette.marigold, width: 1.4),
          ),
          child: Text(
            '${s.year}',
            style: const TextStyle(
              color: Palette.marigold,
              fontWeight: FontWeight.w700,
              fontSize: 15,
              letterSpacing: 1.5,
            ),
          ),
        ),
      Text(
        s.titleFor(lang),
        textAlign: TextAlign.center,
        style: _white.copyWith(
          fontFamily: displayFont,
          fontSize: 29,
          height: 1.3,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 14),
      Container(
        width: 56,
        height: 2,
        color: Palette.marigold.withValues(alpha: 0.7),
      ),
      const SizedBox(height: 16),
      Text(
        s.textFor(lang),
        textAlign: TextAlign.center,
        style: _white.copyWith(
          fontSize: 17,
          height: 1.6,
          color: Colors.white.withValues(alpha: 0.9),
        ),
      ),
    ]);
  }

  Widget _katha(BuildContext context, Story s) {
    final lang = app.lang ?? 'mr';
    final image = s.image;
    return _scroll([
      if (image != null)
        ArtFigure(
          url: image,
          height: fit ? 160 : 300,
          glow: Palette.marigold,
          fallback: const Icon(
            Icons.auto_stories_rounded,
            color: Palette.marigold,
            size: 96,
          ),
        ),
      const SizedBox(height: 14),
      Text(
        s.titleFor(lang),
        textAlign: TextAlign.center,
        style: _white.copyWith(
          fontFamily: displayFont,
          fontSize: 28,
          height: 1.3,
          fontWeight: FontWeight.w700,
          shadows: const [Shadow(color: Colors.black54, blurRadius: 8)],
        ),
      ),
      const SizedBox(height: 12),
      Container(
        width: 56,
        height: 2,
        color: Palette.marigold.withValues(alpha: 0.8),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.38),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Text(
          s.textFor(lang),
          textAlign: TextAlign.center,
          style: _white.copyWith(
            fontSize: fit ? 14.5 : 16.5,
            height: fit ? 1.5 : 1.6,
            color: Colors.white.withValues(alpha: 0.95),
          ),
        ),
      ),
    ]);
  }

  Widget _thought(BuildContext context, Story s) {
    final motivation = s.kind == 'motivation';
    return _scroll([
      Icon(
        motivation ? Icons.wb_sunny_rounded : Icons.format_quote_rounded,
        color: Palette.marigold,
        size: 56,
      ),
      const SizedBox(height: 18),
      Text(
        s.textFor(app.lang ?? 'mr'),
        textAlign: TextAlign.center,
        style: _white.copyWith(
          fontFamily: displayFont,
          fontSize: 28,
          height: 1.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    ]);
  }

  Widget _abhang(BuildContext context, Story s) {
    final sant = app.santCatalog?.byKey(s.sant);
    final meaning = s.meaningFor(app.lang ?? 'mr');
    return _scroll([
      Container(
        padding: const EdgeInsets.all(4),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Palette.marigold,
        ),
        child: ClipOval(child: SantPortrait(sant: sant, size: 140)),
      ),
      const SizedBox(height: 12),
      if (sant != null)
        Text(
          app.t(sant.nameKey),
          style: const TextStyle(
            color: Palette.marigold,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      const SizedBox(height: 18),
      Text(
        s.textFor(app.lang ?? 'mr'),
        textAlign: TextAlign.center,
        style: _white.copyWith(
          fontFamily: displayFont,
          fontSize: 23,
          height: 1.6,
        ),
      ),
      if (meaning != null && meaning.isNotEmpty) ...[
        const SizedBox(height: 22),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                app.t('stories.meaning'),
                style: const TextStyle(
                  color: Palette.marigold,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(meaning, style: _white.copyWith(fontSize: 15, height: 1.5)),
            ],
          ),
        ),
      ],
    ]);
  }
}

/// A tear-off calendar leaf: the month on a red band, the day large below.
class CalendarLeaf extends StatelessWidget {
  const CalendarLeaf({
    super.key,
    required this.day,
    required this.month,
    this.width = 120,
  });

  final int day;
  final String month;
  final double width;

  @override
  Widget build(BuildContext context) {
    final w = width;
    return Container(
      width: w,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8EC),
        borderRadius: BorderRadius.circular(w * 0.12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: w * 0.2,
            offset: Offset(0, w * 0.06),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            color: Palette.kumkum,
            padding: EdgeInsets.symmetric(vertical: w * 0.06),
            alignment: Alignment.center,
            child: Text(
              month,
              maxLines: 1,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: w * 0.14,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: w * 0.04),
            child: Text(
              '$day',
              style: TextStyle(
                color: Palette.ink,
                fontFamily: displayFont,
                fontSize: w * 0.46,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const double _shareWidth = 360;

/// A story as a 9:16 image for WhatsApp status and Instagram stories: its
/// label and the date at the top, the story in the middle, BappaApp at the
/// foot. The top and bottom stay clear for the apps' own bars.
class StoryShareCard extends StatelessWidget {
  const StoryShareCard({super.key, required this.story});

  final DayStory story;

  static const size = Size(_shareWidth, _shareWidth * 16 / 9);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = DateTime.now();
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: SizedBox.fromSize(
        size: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: _StoryViewerState.backgroundOf(story),
          ),
          child: _WithScene(
            story: story,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 56, 0, 40),
              child: Column(
                children: [
                  Expanded(
                    child: _Content(story: story, app: app, fit: true),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Image.asset(
                            BrandMark.asset,
                            width: 36,
                            height: 36,
                          ),
                        ),
                        const SizedBox(width: 9),
                        const Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                appName,
                                style: TextStyle(
                                  fontFamily: displayFont,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                  color: Palette.marigold,
                                  height: 1.1,
                                ),
                              ),
                              Text(
                                'www.bappaapp.com',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomRight,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                shareDate(app.strings, now),
                                key: const Key('share-date'),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "17 डिसेंबर 2026": the day a story was shared, in the user's language,
/// or 17-12-2026 when the month names are missing.
String shareDate(Strings s, DateTime d) => s.has('month.${d.month}')
    ? '${d.day} ${s.t('month.${d.month}')} ${d.year}'
    : FormFieldDef.formatDate(d);

/// The story's scene plate, if it has one: the deity's, or the story's.
String? sceneOf(DayStory s) => s.darshan?.deity.sceneUrl ?? s.story?.scene;

/// [child] over the story's scene, when it has one.
class _WithScene extends StatelessWidget {
  const _WithScene({required this.story, required this.child});

  final DayStory story;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scene = sceneOf(story);
    if (scene == null) return child;
    return Stack(
      fit: StackFit.expand,
      children: [
        SceneBackdrop(url: scene),
        child,
      ],
    );
  }
}
