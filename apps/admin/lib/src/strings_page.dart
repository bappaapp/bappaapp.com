import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_app.dart';
import 'widgets.dart';

/// Side-by-side translation editor: English as reference, one target language
/// editable (CFG-2, CFG-14). Empty means the app falls back to another language.
class StringsPage extends StatefulWidget {
  const StringsPage({super.key});

  @override
  State<StringsPage> createState() => _StringsPageState();
}

class _StringsPageState extends State<StringsPage> {
  String _target = 'mr';
  String _prefix = '';

  @override
  Widget build(BuildContext context) {
    final api = AdminScope.of(context).api;
    return Loader<List<Language>>(
      load: api.adminLanguages,
      builder: (context, langs, _) {
        final others = langs.where((l) => l.code != 'en').toList();
        if (others.isNotEmpty && !others.any((l) => l.code == _target)) {
          _target = others.first.code;
        }
        return Loader<StringTable>(
          key: ValueKey('$_target|$_prefix'),
          load: () => api.adminStrings(['en', _target], prefix: _prefix),
          builder: (context, table, reload) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 260,
                      child: DropdownButtonFormField<String>(
                        initialValue: _target,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Translate into',
                        ),
                        items: [
                          for (final l in others)
                            DropdownMenuItem(
                              value: l.code,
                              child: Text(
                                '${l.nativeName} (${l.code}, ${l.status})',
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => _target = v!),
                      ),
                    ),
                    SizedBox(
                      width: 220,
                      child: TextFormField(
                        initialValue: _prefix,
                        decoration: const InputDecoration(
                          labelText: 'Key starts with',
                          hintText: 'home.',
                        ),
                        onFieldSubmitted: (v) =>
                            setState(() => _prefix = v.trim()),
                      ),
                    ),
                    Text(
                      '${table.keys.length} keys, '
                      '${table.keys.where((k) => table.value(k, _target).isEmpty).length} missing in $_target',
                    ),
                    FilledButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('New key'),
                      onPressed: () async {
                        if (await _newKey(context, api)) reload();
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.separated(
                  itemCount: table.keys.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final key = table.keys[i];
                    return _StringRow(
                      key: ValueKey('$key|$_target'),
                      stringKey: key,
                      english: table.value(key, 'en'),
                      lang: _target,
                      value: table.value(key, _target),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<bool> _newKey(BuildContext context, BappaApi api) async {
    final key = TextEditingController();
    final en = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New string'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: key,
                decoration: const InputDecoration(
                  labelText: 'Key',
                  hintText: 'home.festival_banner',
                ),
              ),
              TextField(
                controller: en,
                decoration: const InputDecoration(labelText: 'English text'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return false;
    return runAction(
      context,
      () => api.setString('en', key.text.trim(), en.text.trim()),
      success: 'Added ${key.text}',
    );
  }
}

class _StringRow extends StatefulWidget {
  const _StringRow({
    super.key,
    required this.stringKey,
    required this.english,
    required this.lang,
    required this.value,
  });

  final String stringKey, english, lang, value;

  @override
  State<_StringRow> createState() => _StringRowState();
}

class _StringRowState extends State<_StringRow> {
  late final _ctrl = TextEditingController(text: widget.value);
  late String _saved = widget.value;

  bool get _dirty => _ctrl.text != _saved;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final api = AdminScope.of(context).api;
    final value = _ctrl.text;
    if (await runAction(
      context,
      () => api.setString(widget.lang, widget.stringKey, value),
    )) {
      setState(() => _saved = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mono = Theme.of(context).textTheme.bodySmall
        ?.copyWith(fontFamily: 'monospace');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 200,
            child: SelectableText(widget.stringKey, style: mono),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(widget.english)),
          const SizedBox(width: 16),
          Expanded(
            child: TextField(
              controller: _ctrl,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Missing: falls back',
                filled: _saved.isEmpty,
              ),
              maxLines: null,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _save(),
            ),
          ),
          SizedBox(
            width: 48,
            child: _dirty
                ? IconButton(
                    tooltip: 'Save',
                    icon: const Icon(Icons.save),
                    onPressed: _save,
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
