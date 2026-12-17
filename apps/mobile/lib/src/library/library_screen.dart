import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../screens/async_view.dart';
import '../screens/content_detail_screen.dart';
import '../ui/art.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// The reading tab: shelves of aartis, stotras, mantras, home remedies and
/// whatever else "master.library" lists. A shelf opens on its categories,
/// a category on its items, and an item on its text.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: app.t('library.title'),
            subtitle: app.t('library.subtitle'),
            gradient: Gradients.sunrise,
          ),
          Expanded(
            child: AsyncView<List<LibraryShelf>>(
              load: () => app.api.library(lang: app.lang!),
              builder: (context, shelves) => GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 120),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.82,
                ),
                itemCount: shelves.length,
                itemBuilder: (context, i) => FadeSlideIn(
                  index: i,
                  child: _ShelfTile(shelf: shelves[i]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens [shelf]: on its categories when it has more than one with
/// something to read, otherwise straight on its items.
void openShelf(BuildContext context, LibraryShelf shelf) {
  final filled = shelf.filled;
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => filled.length > 1 && !shelf.flat
          ? ShelfScreen(shelf: shelf)
          : ShelfItemsScreen(shelf: shelf),
    ),
  );
}

class _ShelfTile extends StatelessWidget {
  const _ShelfTile({required this.shelf});

  final LibraryShelf shelf;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final empty = shelf.count == 0;
    return Pressable(
      key: Key('shelf-${shelf.key}'),
      onTap: empty ? null : () => openShelf(context, shelf),
      child: Opacity(
        opacity: empty ? 0.72 : 1,
        child: GradientPanel(
          gradient: Gradients.named(shelf.gradient),
          padding: const EdgeInsets.all(16),
          mandalaSize: 180,
          mandalaAlignment: const Alignment(1.6, -1.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ShelfMark(shelf: shelf),
              const Spacer(),
              Text(
                app.t(shelf.nameKey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: displayFont,
                  fontSize: 24,
                  height: 1.2,
                ),
              ),
              if (shelf.descKey.isNotEmpty)
                Text(
                  app.t(shelf.descKey),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, height: 1.3),
                ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  empty
                      ? app.t('library.soon')
                      : app.t('library.count', count: shelf.count),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The shelf's picture: its icon, or its glyph (e.g. ॐ), on a soft disc.
class _ShelfMark extends StatelessWidget {
  const _ShelfMark({required this.shelf});

  final LibraryShelf shelf;
  static const double size = 52;

  static const _icons = {
    'flame': Icons.local_fire_department_rounded,
    'book': Icons.menu_book_rounded,
    'leaf': Icons.spa_rounded,
    'bell': Icons.notifications_active_rounded,
    'flower': Icons.local_florist_rounded,
    'music': Icons.music_note_rounded,
    'heart': Icons.favorite_rounded,
    'story': Icons.auto_stories_rounded,
  };

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.22),
      shape: BoxShape.circle,
    ),
    child: shelf.glyph.isNotEmpty
        ? Text(
            shelf.glyph,
            style: TextStyle(
              fontFamily: displayFont,
              fontSize: size * 0.5,
              height: 1.1,
            ),
          )
        : Icon(
            _icons[shelf.icon] ?? Icons.auto_stories_rounded,
            size: size * 0.52,
          ),
  );
}

/// A shelf's categories, with "All" first.
class ShelfScreen extends StatelessWidget {
  const ShelfScreen({super.key, required this.shelf});

  final LibraryShelf shelf;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final gradient = Gradients.named(shelf.gradient);
    final tiles = <(String, String?, int)>[
      (app.t('library.all'), null, shelf.count),
      for (final c in shelf.filled) (app.t(c.nameKey), c.key, c.count),
    ];
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: app.t(shelf.nameKey),
            subtitle: shelf.descKey.isEmpty ? null : app.t(shelf.descKey),
            gradient: gradient,
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.35,
              ),
              itemCount: tiles.length,
              itemBuilder: (context, i) {
                final (name, key, count) = tiles[i];
                return FadeSlideIn(
                  index: i,
                  child: Pressable(
                    key: Key('category-${key ?? 'all'}'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            ShelfItemsScreen(shelf: shelf, category: key),
                      ),
                    ),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _DeityBadge(
                              deity: key == null
                                  ? null
                                  : app.config?.deity(key),
                              glyph: key == null ? null : name.characters.first,
                              icon: key == null ? Icons.apps_rounded : null,
                              gradient: key == null
                                  ? gradient
                                  : Gradients.forKey(key),
                              size: 42,
                            ),
                            const Spacer(),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: displayFont,
                                fontSize: 19,
                              ),
                            ),
                            Text(
                              app.t('library.count', count: count),
                              style: TextStyle(
                                fontSize: 13,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The items on a shelf, in one category or all of them.
class ShelfItemsScreen extends StatelessWidget {
  const ShelfItemsScreen({super.key, required this.shelf, this.category});

  final LibraryShelf shelf;
  final String? category;

  String? _categoryName(AppState app, String key) {
    for (final c in shelf.categories) {
      if (c.key == key) return app.t(c.nameKey);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final gradient = Gradients.named(shelf.gradient);
    final shelfName = app.t(shelf.nameKey);
    final categoryName = category == null
        ? null
        : _categoryName(app, category!);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: categoryName ?? shelfName,
            subtitle: categoryName == null ? null : shelfName,
            gradient: gradient,
          ),
          Expanded(
            child: AsyncView<List<ContentSummary>>(
              load: () async {
                final items = await app.api.contentList(
                  type: shelf.type,
                  category: category,
                  lang: app.lang!,
                );
                if (category != null) return items;
                // All together: keep each category's items side by side, in
                // the shelf's order.
                final order = [for (final c in shelf.categories) c.key];
                int rank(ContentSummary it) {
                  final i = order.indexOf(it.category);
                  return i < 0 ? order.length : i;
                }

                return [
                  for (final (_, it)
                      in [for (final (i, it) in items.indexed) (i, it)]
                        ..sort((a, b) {
                          final c = rank(a.$2).compareTo(rank(b.$2));
                          return c != 0 ? c : a.$1.compareTo(b.$1);
                        }))
                    it,
                ];
              },
              builder: (context, items) => items.isEmpty
                  ? Center(child: Text(app.t('library.empty')))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final it = items[i];
                        // An aarti of a known deity is titled by the deity,
                        // with its own name under it. Otherwise, with all
                        // categories mixed, say which one each is in.
                        final deity = app.config?.deity(
                          it.deity.isEmpty ? it.category : it.deity,
                        );
                        final title = deity == null
                            ? it.title
                            : app.t(deity.nameKey);
                        final sub = deity != null
                            ? it.title
                            : category == null && it.category.isNotEmpty
                            ? _categoryName(app, it.category)
                            : null;
                        return FadeSlideIn(
                          index: i,
                          child: Pressable(
                            key: Key('item-${it.slug}'),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ContentDetailScreen(
                                  slug: it.slug,
                                  prose: shelf.isProse,
                                  noteKey: shelf.noteKey,
                                  subtitle: categoryName ?? sub ?? shelfName,
                                  gradient: gradient,
                                ),
                              ),
                            ),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    _DeityBadge(
                                      deity: deity,
                                      glyph: title.characters.first,
                                      gradient: Gradients.forKey(
                                        it.category.isEmpty
                                            ? it.slug
                                            : it.category,
                                      ),
                                      size: 52,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            title,
                                            style: const TextStyle(
                                              fontFamily: displayFont,
                                              fontSize: 19,
                                            ),
                                          ),
                                          if (sub != null)
                                            Text(
                                              sub,
                                              style: TextStyle(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: scheme.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A [GradientBadge] that shows the deity's face when the library has their
/// picture, and the glyph or icon while it loads or when it has none.
class _DeityBadge extends StatelessWidget {
  const _DeityBadge({
    required this.deity,
    this.glyph,
    this.icon,
    required this.gradient,
    required this.size,
  });

  final Deity? deity;
  final String? glyph;
  final IconData? icon;
  final Gradient gradient;
  final double size;

  @override
  Widget build(BuildContext context) {
    final plain = GradientBadge(
      glyph: glyph,
      icon: icon,
      gradient: gradient,
      size: size,
    );
    final url = deity?.imageUrl;
    if (url == null) return plain;
    return Container(
      key: Key('deity-badge-${deity!.key}'),
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: ArtImage(
        faceOf(url),
        width: size,
        height: size,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        fallback: plain,
      ),
    );
  }
}
