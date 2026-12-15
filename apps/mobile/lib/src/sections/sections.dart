import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../screens/aarti_detail_screen.dart';
import '../screens/async_view.dart';

typedef SectionBuilder = Widget Function(
  BuildContext context,
  SectionConfig config,
);

/// Section types the app can draw. The server sends a list of sections; any
/// type missing here is skipped, so the server can add new types safely.
final Map<String, SectionBuilder> sectionBuilders = {
  'banner': (_, c) => BannerSection(config: c),
  'aarti_of_day': (_, c) => AartiOfDaySection(config: c),
  'create_shortcuts': (_, c) => CreateShortcutsSection(config: c),
  'jap_card': (_, c) => JapCardSection(config: c),
  'mandal_feed': (_, c) => MandalFeedSection(config: c),
};

Widget buildSection(BuildContext context, SectionConfig config) => KeyedSubtree(
  key: ValueKey(config.id),
  child:
      sectionBuilders[config.type]?.call(context, config) ??
      const SizedBox.shrink(),
);

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class BannerSection extends StatelessWidget {
  const BannerSection({super.key, required this.config});
  final SectionConfig config;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.all(16),
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Icon(
              Icons.temple_hindu,
              size: 48,
              color: scheme.onPrimaryContainer,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                app.t(config.str('title_key') ?? 'home.title'),
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(color: scheme.onPrimaryContainer),
              ),
            ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(app.t('home.aarti_of_day')),
        AsyncView<ContentItem>(
          load: () => app.api.content(slug, lang: app.lang!),
          builder: (context, item) => Card(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: ListTile(
              leading: const Icon(Icons.music_note),
              title: Text(item.title),
              subtitle: Text(
                item.original.split('\n').first,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AartiDetailScreen(slug: slug),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class CreateShortcutsSection extends StatelessWidget {
  const CreateShortcutsSection({super.key, required this.config});
  final SectionConfig config;

  static const _icons = {
    'biodata': Icons.description_outlined,
    'invite': Icons.mail_outline,
    'greeting': Icons.celebration_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(app.t('home.create')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in config.strings('items'))
                ActionChip(
                  avatar: Icon(_icons[item] ?? Icons.add),
                  label: Text(app.t('create.$item')),
                  // TODO(M4, M5): biodata, invitation and greeting makers.
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(app.t('create.coming_soon'))),
                  ),
                ),
            ],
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
    return ListenableBuilder(
      listenable: app.jap,
      builder: (context, _) => Card(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: ListTile(
          leading: const Icon(Icons.self_improvement),
          title: Text(config.str('mantra') ?? app.t('nav.jap')),
          subtitle: Text(app.t('jap.today', count: app.jap.today)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => app.tab.value = 2,
        ),
      ),
    );
  }
}

class MandalFeedSection extends StatelessWidget {
  const MandalFeedSection({super.key, required this.config});
  final SectionConfig config;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(app.t('mandal.list_title')),
        AsyncView<List<Mandal>>(
          load: () => app.api.mandals(
            region: app.region,
            limit: config.integer('limit') ?? 5,
          ),
          builder: (context, mandals) => mandals.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(app.t('mandal.empty')),
                )
              : Column(
                  children: [for (final m in mandals) MandalTile(mandal: m)],
                ),
        ),
      ],
    );
  }
}

class MandalTile extends StatelessWidget {
  const MandalTile({super.key, required this.mandal});
  final Mandal mandal;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const CircleAvatar(child: Icon(Icons.groups)),
    title: Row(
      children: [
        Flexible(child: Text(mandal.name, overflow: TextOverflow.ellipsis)),
        if (mandal.verified)
          const Padding(
            padding: EdgeInsets.only(left: 4),
            child: Icon(Icons.verified, size: 16),
          ),
      ],
    ),
    subtitle: Text(mandal.city),
    trailing: Text('${mandal.followers}'),
  );
}
