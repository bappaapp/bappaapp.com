import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../darshan/darshan_art.dart';
import '../darshan/deity_art.dart';
import '../ui/art.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../panchang/moon_phase.dart';
import 'sant_portrait.dart';
import 'story_viewer.dart';

/// One story of the day: today's darshan, today's panchang, or one from
/// the server.
class DayStory {
  const DayStory.darshan(Darshan this.darshan) : story = null, panchang = null;
  const DayStory.panchang(Panchang this.panchang)
    : darshan = null,
      story = null;
  const DayStory.of(Story this.story) : darshan = null, panchang = null;

  final Darshan? darshan;
  final Panchang? panchang;
  final Story? story;

  /// "darshan", "panchang", or the story's kind; used to remember what was
  /// seen.
  String get id => darshan != null
      ? 'darshan'
      : panchang != null
      ? 'panchang'
      : story!.kind;

  String labelKey(AppState app) {
    final s = story;
    if (s != null && s.isAbhang && s.sant.isNotEmpty) {
      final sant = app.santCatalog?.byKey(s.sant);
      if (sant != null) return sant.nameKey;
    }
    return 'stories.$id';
  }
}

/// Today's stories: the darshan, the panchang, then the server's.
List<DayStory> todaysStories(AppState app) => [
  if (app.darshan != null) DayStory.darshan(app.darshan!),
  if (app.panchang != null) DayStory.panchang(app.panchang!),
  for (final s in app.stories ?? const <Story>[]) DayStory.of(s),
];

/// The row of story circles at the top of the home screen. Opening one
/// plays every story from there on; seen ones lose their saffron ring.
class StoriesRow extends StatefulWidget {
  const StoriesRow({super.key});

  @override
  State<StoriesRow> createState() => _StoriesRowState();
}

class _StoriesRowState extends State<StoriesRow> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final app = AppScope.read(context);
      app.ensureDarshanFresh();
      app.ensurePanchangFresh();
      app.ensureStoriesFresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final items = todaysStories(app);
    if (items.isEmpty) return const SizedBox.shrink();
    final seen = app.seenStories;
    return SizedBox(
      height: 116,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final it = items[i];
          return Pressable(
            key: Key('story-${it.id}'),
            onTap: () => openStories(context, items, i),
            child: SizedBox(
              width: 76,
              child: Column(
                children: [
                  StoryCircle(story: it, seen: seen.contains(it.id), size: 72),
                  const SizedBox(height: 6),
                  Text(
                    app.t(it.labelKey(app)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A story's picture in its ring: saffron while unseen, quiet once seen.
class StoryCircle extends StatelessWidget {
  const StoryCircle({
    super.key,
    required this.story,
    this.seen = false,
    this.size = 72,
  });

  final DayStory story;
  final bool seen;
  final double size;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final inner = size - size * 0.16;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.05),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: seen
            ? null
            : const SweepGradient(
                colors: [
                  Palette.marigold,
                  Palette.brand,
                  Palette.kumkum,
                  Color(0xFFFF8A4C),
                  Palette.marigold,
                ],
              ),
        color: seen ? const Color(0xFFE0D2C6) : null,
      ),
      child: Container(
        padding: EdgeInsets.all(size * 0.03),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
        ),
        child: ClipOval(
          child: SizedBox.square(
            dimension: inner,
            child: _picture(app, story, inner),
          ),
        ),
      ),
    );
  }

  static Widget _picture(AppState app, DayStory it, double size) {
    final d = it.darshan;
    if (d != null) {
      final drawn = DecoratedBox(
        decoration: BoxDecoration(gradient: d.deity.gradient),
        child: DeityArt.has(d.deity.key)
            ? DeityArt(
                deityKey: d.deity.key,
                size: size,
                accent: d.deity.accent,
              )
            : Center(
                child: Text(
                  d.deity.symbol,
                  style: TextStyle(
                    fontFamily: displayFont,
                    fontSize:
                        size *
                        (d.deity.symbol.characters.length > 2 ? 0.26 : 0.38),
                    color: d.deity.accent,
                    height: 1.2,
                  ),
                ),
              ),
      );
      final url = d.deity.imageUrl;
      if (url == null) return drawn;
      return DecoratedBox(
        decoration: BoxDecoration(gradient: d.deity.gradient),
        child: ArtImage(faceOf(url), fit: BoxFit.cover, fallback: drawn),
      );
    }
    final p = it.panchang;
    if (p != null) {
      return DecoratedBox(
        decoration: const BoxDecoration(gradient: panchangGradient),
        child: Center(
          child: MoonPhase(tithi: p.tithi.index, size: size * 0.9),
        ),
      );
    }
    final s = it.story!;
    if (s.isAbhang) {
      return SantPortrait(sant: app.santCatalog?.byKey(s.sant), size: size);
    }
    final image = s.image;
    if (s.isKatha && image != null) {
      return DecoratedBox(
        decoration: const BoxDecoration(gradient: kathaGradient),
        child: ArtImage(
          faceOf(image),
          fit: BoxFit.cover,
          fallback: Icon(
            Icons.auto_stories_rounded,
            color: Palette.marigold,
            size: size * 0.46,
          ),
        ),
      );
    }
    if (s.isDinvishesh) {
      final now = DateTime.now();
      return DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3B5BA5), Color(0xFF1A1F3D)],
          ),
        ),
        child: Center(
          child: CalendarLeaf(
            day: now.day,
            month: app.strings.has('month.${now.month}')
                ? app.t('month.${now.month}')
                : '${now.month}',
            width: size * 0.5,
          ),
        ),
      );
    }
    final motivation = s.kind == 'motivation';
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: motivation ? Gradients.gold : Gradients.sunrise,
      ),
      child: Icon(
        motivation ? Icons.wb_sunny_rounded : Icons.format_quote_rounded,
        color: Colors.white,
        size: size * 0.48,
      ),
    );
  }
}

/// The panchang story's colours: the same kumkum as the home panchang card.
const panchangGradient = Gradients.kumkum;

/// Behind a katha: the deep blue-green of an epic's night.
const kathaGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFF1F4A4A), Color(0xFF13262B), Color(0xFF0B1316)],
);
