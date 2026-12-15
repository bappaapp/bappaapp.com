import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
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
      appBar: AppBar(title: Text(app.t('aarti.list_title'))),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final d in deities)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilterChip(
                      label: Text(app.t(d.nameKey)),
                      selected: _deity == d.key,
                      onSelected: (on) =>
                          setState(() => _deity = on ? d.key : null),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AsyncView<List<ContentSummary>>(
              key: ValueKey(_deity),
              load: () => app.api.contentList(deity: _deity, lang: app.lang!),
              builder: (context, items) => ListView(
                children: [
                  for (final it in items)
                    ListTile(
                      leading: const Icon(Icons.music_note),
                      title: Text(it.title),
                      subtitle: Text(app.t('deity.${it.deity}')),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AartiDetailScreen(slug: it.slug),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
