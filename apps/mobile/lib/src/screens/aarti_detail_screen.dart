import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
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
    return AsyncView<ContentItem>(
      load: () => app.api.content(widget.slug, lang: app.lang!),
      builder: (context, item) {
        final body = Theme.of(context).textTheme.bodyLarge!;
        return Scaffold(
          appBar: AppBar(
            title: Text(item.title),
            actions: [
              IconButton(
                icon: const Icon(Icons.text_decrease),
                onPressed: _scale > 0.9
                    ? () => setState(() => _scale -= 0.2)
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.text_increase),
                onPressed: _scale < 2.4
                    ? () => setState(() => _scale += 0.2)
                    : null,
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Wrap(
                spacing: 8,
                children: [
                  if (item.transliteration.isNotEmpty)
                    FilterChip(
                      label: Text(app.t('aarti.transliteration')),
                      selected: _transliteration,
                      onSelected: (v) => setState(() => _transliteration = v),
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
              Text(
                item.original,
                style: body.copyWith(
                  fontSize: body.fontSize! * _scale,
                  height: 1.6,
                ),
              ),
              if (_transliteration) ...[
                const Divider(height: 32),
                Text(
                  item.transliteration,
                  style: body.copyWith(
                    fontSize: body.fontSize! * _scale * 0.9,
                    height: 1.6,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              if (_meaning) ...[
                const Divider(height: 32),
                Text(
                  item.meaning,
                  style: body.copyWith(
                    fontSize: body.fontSize! * _scale * 0.9,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
