import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'async_view.dart';

/// One item from the library: an aarti, stotra, mantra, remedy, ... in its
/// original script, with optional transliteration and meaning in the user's
/// language (FR-1.2), and adjustable text size. Verse is centred like a
/// printed aarti book; prose reads as left-aligned paragraphs.
class ContentDetailScreen extends StatefulWidget {
  const ContentDetailScreen({
    super.key,
    required this.slug,
    this.prose = false,
    this.noteKey = '',
    this.subtitle,
    this.gradient = Gradients.dusk,
  });

  final String slug;
  final bool prose;

  /// A string shown above the text, e.g. a health disclaimer.
  final String noteKey;

  /// Under the title; the deity's name when not given.
  final String? subtitle;
  final LinearGradient gradient;

  @override
  State<ContentDetailScreen> createState() => _ContentDetailScreenState();
}

class _ContentDetailScreenState extends State<ContentDetailScreen> {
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
              backgroundColor: widget.gradient.colors.last,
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
                  gradient: widget.gradient,
                  radius: BorderRadius.zero,
                  mandalaSize: 300,
                  mandalaAlignment: const Alignment(1.3, 0.4),
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        widget.subtitle ??
                            (item.deity.isEmpty
                                ? ''
                                : app.t('deity.${item.deity}')),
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
                  if (widget.noteKey.isNotEmpty)
                    _Note(text: app.t(widget.noteKey)),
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
                    key: const Key('content-text'),
                    text: item.original,
                    size: 17 * _scale,
                    color: scheme.onSurface,
                    prose: widget.prose,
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
                      prose: true,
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

/// A health or usage note above the text.
class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const Key('content-note'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: scheme.onSecondaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: scheme.onSecondaryContainer, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

/// Text on a paper-coloured card: verse centred like a printed aarti book,
/// prose as left-aligned paragraphs in the interface font.
class _Lyrics extends StatelessWidget {
  const _Lyrics({
    super.key,
    required this.text,
    required this.size,
    required this.color,
    this.italic = false,
    this.prose = false,
  });

  final String text;
  final double size;
  final Color color;
  final bool italic;
  final bool prose;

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
        crossAxisAlignment: prose
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.center,
        children: [
          if (!prose) ...[
            Mandala(size: 44, color: scheme.primary, opacity: 0.6),
            const SizedBox(height: 12),
          ],
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(
              fontFamily: prose ? uiFont : displayFont,
              fontSize: size,
              height: prose ? 1.6 : 1.75,
              color: color,
              fontStyle: italic ? FontStyle.italic : FontStyle.normal,
            ),
            child: Text(
              text,
              textAlign: prose ? TextAlign.start : TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
