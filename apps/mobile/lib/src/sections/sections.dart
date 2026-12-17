import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../biodata/biodata_list_screen.dart';
import '../cards/card_occasions_screen.dart';
import '../panchang/panchang_card.dart';
import '../screens/content_detail_screen.dart';
import '../screens/async_view.dart';
import '../screens/jap_screen.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

typedef SectionBuilder = Widget Function(
  BuildContext context,
  SectionConfig config,
);

/// Section types the app can draw. The server sends a list of sections; any
/// type missing here is skipped, so the server can add new types safely.
final Map<String, SectionBuilder> sectionBuilders = {
  'banner': (_, c) => BannerSection(config: c),
  'panchang': (_, c) => PanchangSection(config: c),
  'aarti_of_day': (_, c) => AartiOfDaySection(config: c),
  'create_shortcuts': (_, c) => CreateShortcutsSection(config: c),
  'jap_card': (_, c) => JapCardSection(config: c),
};

Widget buildSection(BuildContext context, SectionConfig config) => KeyedSubtree(
  key: ValueKey(config.id),
  child:
      sectionBuilders[config.type]?.call(context, config) ??
      const SizedBox.shrink(),
);

const _sidePadding = EdgeInsets.symmetric(horizontal: 16);

/// A large gradient card with the day's title, such as "Today" or a festival.
class BannerSection extends StatelessWidget {
  const BannerSection({super.key, required this.config});
  final SectionConfig config;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: GradientPanel(
        gradient: Gradients.sunrise,
        mandalaSize: 260,
        mandalaAlignment: const Alignment(1.6, 0),
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      '॥ श्री ॥',
                      style: TextStyle(fontFamily: displayFont, fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    app.t(config.str('title_key') ?? 'home.title'),
                    style: const TextStyle(
                      fontFamily: displayFont,
                      fontSize: 30,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.temple_hindu, size: 64),
          ],
        ),
      ),
    );
  }
}

class AartiOfDaySection extends StatelessWidget {
  const AartiOfDaySection({super.key, required this.config});
  final SectionConfig config;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final slug = config.str('content_slug');
    if (slug == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(app.t('home.aarti_of_day')),
        AsyncView<ContentItem>(
          load: () => app.api.content(slug, lang: app.lang!),
          builder: (context, item) => Padding(
            padding: _sidePadding,
            child: Pressable(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ContentDetailScreen(slug: slug),
                ),
              ),
              child: Card(
                child: Stack(
                  children: [
                    // A large faint Om behind the text.
                    Positioned(
                      right: -8,
                      bottom: -36,
                      child: Text(
                        'ॐ',
                        style: TextStyle(
                          fontFamily: displayFont,
                          fontSize: 150,
                          color: scheme.primary.withValues(alpha: 0.07),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          const GradientBadge(
                            icon: Icons.music_note_rounded,
                            gradient: Gradients.dusk,
                            size: 56,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(fontSize: 22),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.original.split('\n').first,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: displayFont,
                                    fontStyle: FontStyle.italic,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: scheme.primary,
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              color: scheme.onPrimary,
                              size: 20,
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
      ],
    );
  }
}

/// Icons and colours of the creation tools (biodata, invitations,
/// greetings), shared by the home shortcuts and the sadhana tab.
const createIcons = {
  'biodata': Icons.favorite_rounded,
  'invite': Icons.mail_rounded,
  'greeting': Icons.celebration_rounded,
};

const createGradients = {
  'biodata': Gradients.rose,
  'invite': Gradients.sunrise,
  'greeting': Gradients.gold,
};

/// Opens the creation tool [item], or says it is coming soon when the
/// server has not turned it on.
void openCreateTool(BuildContext context, AppState app, String item) {
  final nav = Navigator.of(context);
  if (item == 'biodata' && (app.config?.flag('biodata') ?? false)) {
    nav.push(MaterialPageRoute(builder: (_) => const BiodataListScreen()));
    return;
  }
  // Greetings and invitations open when the server sends occasions for them.
  if ((item == 'greeting' || item == 'invite') &&
      (app.cardCatalog?.ofKind(item).isNotEmpty ?? false)) {
    nav.push(
      MaterialPageRoute(builder: (_) => CardOccasionsScreen(kind: item)),
    );
    return;
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(app.t('create.coming_soon'))));
}

class CreateShortcutsSection extends StatelessWidget {
  const CreateShortcutsSection({super.key, required this.config});
  final SectionConfig config;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final items = config.strings('items');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(app.t('home.create')),
        SizedBox(
          // Extra height below the tiles so their shadows are not clipped.
          height: 192,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final item = items[i];
              final desc = app.strings.has('create.$item.desc')
                  ? app.t('create.$item.desc')
                  : null;
              return Pressable(
                onTap: () => openCreateTool(context, app, item),
                child: SizedBox(
                  width: 150,
                  child: GradientPanel(
                    gradient: createGradients[item] ?? Gradients.forKey(item),
                    radius: BorderRadius.circular(24),
                    padding: const EdgeInsets.all(16),
                    mandalaSize: 150,
                    mandalaOpacity: 0.12,
                    mandalaAlignment: const Alignment(2.2, -2.2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(createIcons[item] ?? Icons.add_rounded),
                        ),
                        const Spacer(),
                        Text(
                          app.t('create.$item'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (desc != null)
                          Text(
                            desc,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.25,
                              color: Colors.white70,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class JapCardSection extends StatelessWidget {
  const JapCardSection({super.key, required this.config});
  final SectionConfig config;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Pressable(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const JapScreen(standalone: true)),
        ),
        child: ListenableBuilder(
          listenable: app.jap,
          builder: (context, _) => GradientPanel(
            gradient: Gradients.kumkum,
            padding: const EdgeInsets.all(20),
            mandalaAlignment: const Alignment(-1.6, 1.8),
            mandalaSize: 200,
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 84,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      BeadRing(count: app.jap.beadInMala, size: 84),
                      Text(
                        '${app.jap.beadInMala}',
                        style: const TextStyle(
                          fontFamily: displayFont,
                          fontSize: 24,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        config.str('mantra') ?? app.t('nav.jap'),
                        style: const TextStyle(
                          fontFamily: displayFont,
                          fontSize: 20,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        app.t('jap.today', count: app.jap.today),
                        style: const TextStyle(color: Colors.white70),
                      ),
                      if (app.strings.has('jap.continue')) ...[
                        const SizedBox(height: 10),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              app.t('jap.continue'),
                              style: const TextStyle(
                                color: Palette.marigold,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: Palette.marigold,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
