import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'async_view.dart';

/// Lyrics in the original script, with optional transliteration and meaning
/// in the user's language (FR-1.2), and adjustable text size.
class AartiDetailScreen extends StatefulWidget {
  const AartiDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  State<AartiDetailScreen> createState() => _AartiDetailScreenState();
}

class _AartiDetailScreenState extends State<AartiDetailScreen> {
  bool _transliteration = false;
  bool _meaning = false;
  double _scale = 1.2;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: AsyncView<ContentItem>(
        load: () => app.api.content(widget.slug, lang: app.lang!),
        builder: (context, item) => CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 220,
              backgroundColor: Palette.maroon,
              foregroundColor: Colors.white,
              title: Text(
                item.title,
                style: const TextStyle(
                  fontFamily: displayFont,
                  color: Colors.white,
                  fontSize: 20,
                ),
              ),
              actions: [
                IconButton(
                  tooltip: app.t('aarti.text_size'),
                  icon: const Icon(Icons.text_decrease),
                  onPressed: _scale > 0.9
                      ? () => setState(() => _scale -= 0.2)
                      : null,
                ),
                IconButton(
                  tooltip: app.t('aarti.text_size'),
                  icon: const Icon(Icons.text_increase),
                  onPressed: _scale < 2.4
                      ? () => setState(() => _scale += 0.2)
                      : null,
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: GradientPanel(
                  radius: BorderRadius.zero,
                  mandalaSize: 300,
                  mandalaAlignment: const Alignment(1.3, 0.4),
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        app.t('deity.${item.deity}'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              sliver: SliverList.list(
                children: [
                  if (item.transliteration.isNotEmpty ||
                      item.meaning.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      children: [
                        if (item.transliteration.isNotEmpty)
                          FilterChip(
                            label: Text(app.t('aarti.transliteration')),
                            selected: _transliteration,
                            onSelected: (v) =>
                                setState(() => _transliteration = v),
                          ),
                        if (item.meaning.isNotEmpty)
                          FilterChip(
                            label: Text(app.t('aarti.meaning')),
                            selected: _meaning,
                            onSelected: (v) => setState(() => _meaning = v),
                          ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  _Lyrics(
                    text: item.original,
                    size: 17 * _scale,
                    color: scheme.onSurface,
                  ),
                  if (_transliteration)
                    _Lyrics(
                      text: item.transliteration,
                      size: 15 * _scale,
                      italic: true,
                      color: scheme.onSurfaceVariant,
                    ),
                  if (_meaning)
                    _Lyrics(
                      text: item.meaning,
                      size: 15 * _scale,
                      color: scheme.onSurfaceVariant,
                      centered: false,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lyrics on a paper-coloured card, centred like a printed aarti book.
class _Lyrics extends StatelessWidget {
  const _Lyrics({
    required this.text,
    required this.size,
    required this.color,
    this.italic = false,
    this.centered = true,
  });

  final String text;
  final double size;
  final Color color;
  final bool italic;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Mandala(size: 44, color: scheme.primary, opacity: 0.6),
          const SizedBox(height: 12),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(
              fontFamily: displayFont,
              fontSize: size,
              height: 1.75,
              color: color,
              fontStyle: italic ? FontStyle.italic : FontStyle.normal,
            ),
            child: Text(
              text,
              textAlign: centered ? TextAlign.center : TextAlign.start,
            ),
          ),
        ],
      ),
    );
  }
}
