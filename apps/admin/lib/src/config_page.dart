import 'dart:convert';

import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_app.dart';
import 'widgets.dart';

const _pretty = JsonEncoder.withIndent('  ');

/// Config documents: home layout, feature flags, forms and master data.
/// Each save is a new draft version; publishing an older version rolls back (CFG-12).
class ConfigPage extends StatefulWidget {
  const ConfigPage({super.key});

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  ConfigSummary? _selected;
  int _refresh = 0;

  @override
  Widget build(BuildContext context) {
    final api = AdminScope.of(context).api;
    return Loader<List<ConfigSummary>>(
      key: ValueKey(_refresh),
      load: api.configDocuments,
      builder: (context, docs, _) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 320,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('New document or variant'),
                    onPressed: () => _edit(
                      context,
                      api,
                      key: '',
                      variant: 'default',
                      scope: {},
                      body: {},
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final d in docs)
                        ListTile(
                          selected:
                              _selected?.key == d.key &&
                              _selected?.variant == d.variant,
                          title: Text(d.key),
                          subtitle: Text(
                            '${d.variant} · '
                            '${d.publishedVersion == null ? 'not published' : 'live v${d.publishedVersion}'}'
                            ' · latest v${d.latestVersion}',
                          ),
                          onTap: () => setState(() => _selected = d),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: _selected == null
                ? const Center(child: Text('Pick a document'))
                : Loader<List<ConfigDocument>>(
                    key: ValueKey(
                      '${_selected!.key}/${_selected!.variant}/$_refresh',
                    ),
                    load: () =>
                        api.configVersions(_selected!.key, _selected!.variant),
                    builder: (context, versions, _) => ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        for (final v in versions) _versionCard(context, api, v),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _versionCard(BuildContext context, BappaApi api, ConfigDocument v) {
    return Card(
      child: ExpansionTile(
        initiallyExpanded: v.status == 'published',
        title: Row(
          children: [
            Text('${v.key} / ${v.variant}  v${v.version}'),
            const SizedBox(width: 12),
            StatusChip(v.status),
          ],
        ),
        subtitle: Text(
          'Created ${v.createdAt.toLocal()}${v.scope.isEmpty ? '' : ' · scope ${jsonEncode(v.scope)}'}',
        ),
        childrenPadding: const EdgeInsets.all(16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            _pretty.convert(v.body),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (v.status != 'published')
                FilledButton(
                  onPressed: () async {
                    final ok = await runAction(
                      context,
                      () => api.publishConfig(v.key, v.variant, v.version),
                      success: 'v${v.version} is live',
                    );
                    if (ok) setState(() => _refresh++);
                  },
                  child: Text(
                    v.status == 'archived'
                        ? 'Roll back to this version'
                        : 'Publish',
                  ),
                ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => _edit(
                  context,
                  api,
                  key: v.key,
                  variant: v.variant,
                  scope: v.scope,
                  body: v.body,
                ),
                child: const Text('Edit as new draft'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    BappaApi api, {
    required String key,
    required String variant,
    required Map<String, dynamic> scope,
    required Map<String, dynamic> body,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _DraftEditor(
        api: api,
        docKey: key,
        variant: variant,
        scope: scope,
        body: body,
      ),
    );
    if (saved == true) setState(() => _refresh++);
  }
}

class _DraftEditor extends StatefulWidget {
  const _DraftEditor({
    required this.api,
    required this.docKey,
    required this.variant,
    required this.scope,
    required this.body,
  });

  final BappaApi api;
  final String docKey, variant;
  final Map<String, dynamic> scope, body;

  @override
  State<_DraftEditor> createState() => _DraftEditorState();
}

class _DraftEditorState extends State<_DraftEditor> {
  late final _key = TextEditingController(text: widget.docKey);
  late final _variant = TextEditingController(text: widget.variant);
  late final _scope = TextEditingController(
    text: _pretty.convert(widget.scope),
  );
  late final _body = TextEditingController(text: _pretty.convert(widget.body));
  String? _error;

  @override
  void dispose() {
    for (final c in [_key, _variant, _scope, _body]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    Map<String, dynamic> scope, body;
    try {
      scope = jsonDecode(_scope.text) as Map<String, dynamic>;
      body = jsonDecode(_body.text) as Map<String, dynamic>;
    } catch (e) {
      setState(() => _error = 'Scope and body must be JSON objects: $e');
      return;
    }
    try {
      await widget.api.createConfigDraft(
        _key.text.trim(),
        _variant.text.trim(),
        scope: scope,
        body: body,
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 12);
    final isNew = widget.docKey.isEmpty;
    return AlertDialog(
      title: Text(
        isNew
            ? 'New config document'
            : 'New draft of ${widget.docKey} / ${widget.variant}',
      ),
      content: SizedBox(
        width: 720,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _key,
                      enabled: isNew,
                      decoration: const InputDecoration(
                        labelText: 'Key',
                        hintText: 'home_layout, feature_flags, form.biodata',
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _variant,
                      decoration: const InputDecoration(
                        labelText: 'Variant',
                        hintText: 'default, ganeshotsav-2027',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Scope: where this variant applies. Fields: langs, regions, min_app_version, '
                'starts_at, ends_at, priority. {} applies everywhere.',
              ),
              TextField(controller: _scope, maxLines: 6, style: mono),
              const SizedBox(height: 16),
              const Text('Body'),
              TextField(controller: _body, maxLines: 18, style: mono),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save draft')),
      ],
    );
  }
}
