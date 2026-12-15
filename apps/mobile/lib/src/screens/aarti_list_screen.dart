import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'aarti_detail_screen.dart';
import 'async_view.dart';

/// The aarti library (FR-1.1), filterable by deity from master data.
class AartiListScreen extends StatefulWidget {
  const AartiListScreen({super.key});

  @override
  State<AartiListScreen> createState() => _AartiListScreenState();
}

class _AartiListScreenState extends State<AartiListScreen> {
  String? _deity;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final deities = app.config?.deities ?? const [];
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: app.t('aarti.list_title'),
            gradient: Gradients.sunrise,
            bottom: deities.isEmpty
                ? null
                : SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final d in deities)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _DeityChip(
                              label: app.t(d.nameKey),
                              selected: _deity == d.key,
                              onTap: () => setState(
                                () => _deity = _deity == d.key ? null : d.key,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
          Expanded(
            child: AsyncView<List<ContentSummary>>(
              key: ValueKey(_deity),
              load: () => app.api.contentList(deity: _deity, lang: app.lang!),
              builder: (context, items) => ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final it = items[i];
                  return FadeSlideIn(
                    index: i,
                    child: Pressable(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AartiDetailScreen(slug: it.slug),
                        ),
                      ),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              GradientBadge(
                                glyph: it.title.characters.first,
                                gradient: Gradients.forKey(it.deity),
                                size: 52,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      it.title,
                                      style: const TextStyle(
                                        fontFamily: displayFont,
                                        fontSize: 19,
                                      ),
                                    ),
                                    Text(
                                      app.t('deity.${it.deity}'),
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: Theme.of(context).colorScheme.primary,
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

class _DeityChip extends StatelessWidget {
  const _DeityChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? Colors.white : Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected ? Palette.kumkum : Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}
