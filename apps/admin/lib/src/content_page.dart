import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_app.dart';
import 'widgets.dart';

/// The content library: aartis, stotras, bhajans and their texts per language.
class ContentPage extends StatefulWidget {
  const ContentPage({super.key});

  @override
  State<ContentPage> createState() => _ContentPageState();
}

class _ContentPageState extends State<ContentPage> {
  int _refresh = 0;

  Future<void> _open(
    BuildContext context,
    ContentRecord record, {
    required bool isNew,
  }) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ContentEditor(record: record, isNew: isNew),
      ),
    );
    if (saved == true) setState(() => _refresh++);
  }

  @override
  Widget build(BuildContext context) {
    final api = AdminScope.of(context).api;
    return Loader<List<ContentSummary>>(
      key: ValueKey(_refresh),
      load: api.adminContent,
      builder: (context, items, _) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: const Text('New item'),
          onPressed: () => _open(
            context,
            ContentRecord(
              slug: '',
              type: 'aarti',
              category: 'ganesh',
              deity: 'ganesh',
              originalLang: 'mr',
            ),
            isNew: true,
          ),
        ),
        body: ListView(
          children: [
            for (final it in items)
              ListTile(
                title: Text(it.title),
                subtitle: Text(
                  [
                    it.slug,
                    it.type,
                    it.category,
                  ].where((v) => v.isNotEmpty).join(' · '),
                ),
                trailing: StatusChip(it.status),
                onTap: () async {
                  ContentRecord? rec;
                  final ok = await runAction(
                    context,
                    () async => rec = await api.contentRecord(it.slug),
                  );
                  if (ok && context.mounted) {
                    await _open(context, rec!, isNew: false);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

class ContentEditor extends StatefulWidget {
  const ContentEditor({super.key, required this.record, required this.isNew});

  final ContentRecord record;
  final bool isNew;

  @override
  State<ContentEditor> createState() => _ContentEditorState();
}

class _ContentEditorState extends State<ContentEditor> {
  late final ContentRecord r = widget.record;

  Future<void> _save() async {
    final api = AdminScope.of(context).api;
    final ok = await runAction(
      context,
      () => api.saveContent(r),
      success: 'Saved ${r.slug}',
    );
    if (ok && mounted) Navigator.pop(context, true);
  }

  Widget _field(
    String label,
    String value,
    ValueChanged<String> onChanged, {
    bool enabled = true,
  }) => SizedBox(
    width: 220,
    child: TextFormField(
      initialValue: value,
      enabled: enabled,
      decoration: InputDecoration(labelText: label),
      onChanged: onChanged,
    ),
  );

  Widget _dropdown(
    String label,
    String value,
    List<String> options,
    ValueChanged<String> onChanged,
  ) => SizedBox(
    width: 180,
    child: DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final o in options) DropdownMenuItem(value: o, child: Text(o)),
      ],
      onChanged: (v) => setState(() => onChanged(v!)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew ? 'New content' : r.slug),
        actions: [
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: const Text('Save'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _field(
                'Slug',
                r.slug,
                (v) => r.slug = v.trim(),
                enabled: widget.isNew,
              ),
              // Type is the library shelf (aarti, stotra, mantra, remedy,
              // ...) and category a category on it, as master.library lists.
              _field('Type (shelf)', r.type, (v) => r.type = v.trim()),
              _field('Category', r.category, (v) => r.category = v.trim()),
              _field('Deity (optional)', r.deity, (v) => r.deity = v.trim()),
              _field(
                'Original language',
                r.originalLang,
                (v) => r.originalLang = v.trim(),
              ),
              _dropdown(
                'Status',
                r.status,
                ContentRecord.statuses,
                (v) => r.status = v,
              ),
              _field(
                'Sort order',
                '${r.sortOrder}',
                (v) => r.sortOrder = int.tryParse(v) ?? 0,
              ),
              SizedBox(
                width: 460,
                child: TextFormField(
                  initialValue: r.audioUrl,
                  decoration: const InputDecoration(labelText: 'Audio URL'),
                  onChanged: (v) => r.audioUrl = v.trim(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Text('Texts', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add text'),
                onPressed: () => setState(
                  () => r.texts.add(
                    ContentText(lang: r.originalLang, kind: 'title', body: ''),
                  ),
                ),
              ),
            ],
          ),
          const Text(
            'Only texts marked published reach the app. Machine translations must be reviewed first.',
          ),
          const SizedBox(height: 8),
          for (final t in r.texts)
            Card(
              key: ObjectKey(t),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 100,
                          child: TextFormField(
                            initialValue: t.lang,
                            decoration: const InputDecoration(
                              labelText: 'Lang',
                            ),
                            onChanged: (v) => t.lang = v.trim(),
                          ),
                        ),
                        _dropdown(
                          'Kind',
                          t.kind,
                          ContentText.kinds,
                          (v) => t.kind = v,
                        ),
                        _dropdown(
                          'Review',
                          t.reviewStatus,
                          ContentText.reviewStates,
                          (v) => t.reviewStatus = v,
                        ),
                        IconButton(
                          tooltip: 'Remove',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => setState(() => r.texts.remove(t)),
                        ),
                      ],
                    ),
                    TextFormField(
                      initialValue: t.body,
                      maxLines: null,
                      minLines: t.kind == 'title' ? 1 : 4,
                      decoration: const InputDecoration(labelText: 'Text'),
                      onChanged: (v) => t.body = v,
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
