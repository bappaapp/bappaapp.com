import 'dart:typed_data';

import 'package:bappa_core/bappa_core.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../screens/login_screen.dart';
import '../ui/widgets.dart';
import 'biodata_preview_screen.dart';

/// Largest photo the server accepts.
const maxPhotoBytes = 2 << 20;

/// Creates or edits one biodata. The form comes from the server config
/// (`form.<field set>`), so admins can add fields without an app release.
class BiodataEditorScreen extends StatefulWidget {
  const BiodataEditorScreen({super.key, this.biodata, this.picker});

  final Biodata? biodata;

  /// Replaceable in tests.
  final ImagePicker? picker;

  @override
  State<BiodataEditorScreen> createState() => _BiodataEditorScreenState();
}

class _BiodataEditorScreenState extends State<BiodataEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late Biodata _b;
  FormSchema? _schema;
  bool _schemaFailed = false;
  Map<String, String> _errors = {};

  Uint8List? _photo;
  bool _photoChanged = false;
  bool _saving = false;
  bool _saved = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final app = AppScope.read(context);
    final catalog = app.biodataCatalog;
    final existing = widget.biodata;
    _b = existing != null
        ? Biodata.fromJson(existing.toJson())
        : Biodata(
            fieldSet: catalog?.fieldSets.first.key ?? 'general',
            template:
                catalog?.templates
                    .firstWhere(
                      (t) => !t.premium,
                      orElse: () => catalog.templates.first,
                    )
                    .key ??
                'classic_saffron',
            header: 'ganesh',
            lang: app.lang ?? 'en',
          );
    _loadSchema();
    if (existing?.hasPhoto == true && existing?.id != null) {
      app.api.biodataPhoto(existing!.id!).then((p) {
        if (mounted && !_photoChanged) setState(() => _photo = p);
      }, onError: (_) {});
    }
  }

  Future<void> _loadSchema() async {
    final app = AppScope.read(context);
    setState(() {
      _schema = null;
      _schemaFailed = false;
    });
    try {
      final form = app.biodataCatalog?.fieldSet(_b.fieldSet).form ?? 'biodata';
      final s = await app.formFor(form);
      if (mounted) setState(() => _schema = s);
    } catch (_) {
      if (mounted) setState(() => _schemaFailed = true);
    }
  }

  void _set(String id, Object? v) => setState(() {
    if (v == null || (v is String && v.isEmpty)) {
      _b.data.remove(id);
    } else {
      _b.data[id] = v;
    }
    _errors.remove(id);
  });

  Future<void> _pickPhoto(ImageSource source) async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final picker = widget.picker ?? ImagePicker();
    final file = await picker.pickImage(
      source: source,
      maxWidth: 1000,
      maxHeight: 1250,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!isJpegOrPng(bytes) || bytes.length > maxPhotoBytes) {
      _toast(messenger, SnackBar(content: Text(app.t('form.invalid'))));
      return;
    }
    setState(() {
      _photo = bytes;
      _photoChanged = true;
    });
  }

  bool _validate() {
    final errs = _schema!.validate(_b.data);
    setState(() => _errors = errs);
    if (errs.isNotEmpty) {
      _toast(
        ScaffoldMessenger.of(context),
        SnackBar(content: Text(AppScope.read(context).t('biodata.fix_fields'))),
      );
    }
    return errs.isEmpty;
  }

  Future<void> _save() async {
    if (_schema == null || !_validate()) return;
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!await ensureLoggedIn(context)) return;
    setState(() => _saving = true);
    try {
      final saved = await app.api.saveBiodata(_b);
      if (_photoChanged) {
        if (_photo != null) {
          await app.api.setBiodataPhoto(
            saved.id!,
            _photo!,
            photoContentType(_photo!),
          );
        } else {
          await app.api.deleteBiodataPhoto(saved.id!);
        }
        _photoChanged = false;
      }
      _b.id = saved.id;
      _b.updatedAt = saved.updatedAt;
      _b.hasPhoto = _photo != null;
      _saved = true;
      _toast(messenger, SnackBar(content: Text(app.t('biodata.saved'))));
    } on ApiException catch (e) {
      final msg = switch (e.status) {
        409 => app.t('biodata.limit'),
        403 when e.code == 'premium_required' => app.t('biodata.premium'),
        422 => app.t('biodata.fix_fields'),
        _ => app.t('common.error'),
      };
      if (e.status == 401) await app.signOut();
      setState(() => _errors = e.fields);
      _toast(messenger, SnackBar(content: Text(msg)));
    } catch (_) {
      _toast(messenger, SnackBar(content: Text(app.t('common.error'))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _preview() {
    if (_schema == null || !_validate()) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            BiodataPreviewScreen(biodata: _b, schema: _schema!, photo: _photo),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_saved);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            app.t(widget.biodata == null ? 'biodata.new' : 'biodata.edit'),
          ),
          actions: [
            IconButton(
              tooltip: app.t('biodata.preview'),
              icon: const Icon(Icons.visibility_outlined),
              onPressed: _schema == null ? null : _preview,
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _schema == null ? null : _preview,
                    child: Text(app.t('biodata.preview')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const Key('biodata-save'),
                    onPressed: _schema == null || _saving ? null : _save,
                    child: _saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(app.t('biodata.save')),
                  ),
                ),
              ],
            ),
          ),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ..._options(app),
              const SizedBox(height: 16),
              _photoRow(app),
              if (_schemaFailed)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: OutlinedButton(
                    onPressed: _loadSchema,
                    child: Text(app.t('common.retry')),
                  ),
                )
              else if (_schema == null)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                ..._fields(app, _schema!),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _options(AppState app) {
    final catalog = app.biodataCatalog;
    final languages = (app.config?.languages ?? const <Language>[])
        .where((l) => l.status != 'draft')
        .toList();
    return [
      if (catalog != null && catalog.fieldSets.length > 1)
        _dropdown<String>(
          label: app.t('biodata.field_set'),
          value: _b.fieldSet,
          items: {for (final f in catalog.fieldSets) f.key: app.t(f.nameKey)},
          onChanged: (v) {
            if (v == null || v == _b.fieldSet) return;
            setState(() => _b.fieldSet = v);
            _loadSchema();
          },
        ),
      if (languages.isNotEmpty) ...[
        _dropdown<String>(
          label: app.t('biodata.language'),
          value: _b.lang,
          items: {for (final l in languages) l.code: l.nativeName},
          onChanged: (v) => setState(() {
            _b.lang = v ?? _b.lang;
            if (_b.secondLang == _b.lang) _b.secondLang = null;
          }),
        ),
        _dropdown<String?>(
          label: app.t('biodata.second_language'),
          value: _b.secondLang,
          items: {
            null: app.t('biodata.none'),
            for (final l in languages)
              if (l.code != _b.lang) l.code: l.nativeName,
          },
          onChanged: (v) => setState(() => _b.secondLang = v),
        ),
      ],
      if (catalog != null)
        _dropdown<String>(
          label: app.t('biodata.header'),
          value: _b.header,
          items: {for (final h in catalog.headers) h.key: app.t(h.labelKey)},
          onChanged: (v) => setState(() => _b.header = v ?? _b.header),
        ),
      if (catalog != null) ...[
        SectionHeader(
          app.t('biodata.template'),
          padding: const EdgeInsets.only(top: 16, bottom: 10),
        ),
        SizedBox(
          height: 96,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final t in catalog.templates) _templateTile(app, t),
            ],
          ),
        ),
      ],
    ];
  }

  Widget _dropdown<T>({
    required String label,
    required T value,
    required Map<T, String> items,
    required ValueChanged<T?> onChanged,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: DropdownButtonFormField<T>(
      key: ValueKey('$label=$value'),
      initialValue: items.containsKey(value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final e in items.entries)
          DropdownMenuItem<T>(value: e.key, child: Text(e.value)),
      ],
      onChanged: onChanged,
    ),
  );

  Widget _templateTile(AppState app, BiodataTemplate t) {
    final selected = t.key == _b.template;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        key: Key('template-${t.key}'),
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          if (t.premium) {
            _toast(
              ScaffoldMessenger.of(context),
              SnackBar(content: Text(app.t('biodata.premium'))),
            );
            return;
          }
          setState(() => _b.template = t.key);
        },
        child: Container(
          width: 96,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Color(
                            t.color('background', fallback: 0xFFFFFFFF),
                          ),
                          border: Border.all(
                            color: Color(t.color('primary')),
                            width: 2,
                          ),
                        ),
                        child: Align(
                          alignment: switch (t.layout) {
                            'modern' => Alignment.centerLeft,
                            _ => Alignment.topCenter,
                          },
                          child: Container(
                            width: t.layout == 'modern' ? 18 : double.infinity,
                            height: t.layout == 'modern' ? double.infinity : 8,
                            color: Color(t.color('accent')),
                          ),
                        ),
                      ),
                    ),
                    if (t.premium)
                      const Positioned(
                        right: 2,
                        top: 2,
                        child: Icon(Icons.lock, size: 16),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                app.t(t.nameKey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photoRow(AppState app) => Row(
    children: [
      Container(
        width: 72,
        height: 90,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: _photo == null
            ? const Icon(Icons.person_outline, size: 36)
            : Image.memory(_photo!, fit: BoxFit.cover),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            OutlinedButton.icon(
              onPressed: () => _pickPhoto(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(
                app.t(
                  _photo == null ? 'biodata.photo_add' : 'biodata.photo_change',
                ),
              ),
            ),
            IconButton.outlined(
              tooltip: app.t('biodata.photo_add'),
              onPressed: () => _pickPhoto(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
            ),
            if (_photo != null)
              TextButton(
                onPressed: () => setState(() {
                  _photo = null;
                  _photoChanged = true;
                }),
                child: Text(app.t('biodata.photo_remove')),
              ),
          ],
        ),
      ),
    ],
  );

  List<Widget> _fields(AppState app, FormSchema schema) => [
    for (final (section, fields) in schema.sections) ...[
      if (section != null)
        SectionHeader(
          app.t(section),
          padding: const EdgeInsets.only(top: 24, bottom: 6),
        ),
      for (final f in fields)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: _field(app, f),
        ),
    ],
  ];

  String? _error(AppState app, FormFieldDef f) {
    final code = _errors[f.id];
    return code == null ? null : app.t('form.$code');
  }

  String _label(AppState app, FormFieldDef f) =>
      f.required ? '${app.t(f.labelKey)} *' : app.t(f.labelKey);

  Widget _field(AppState app, FormFieldDef f) {
    final value = _b.data[f.id];
    final decoration = InputDecoration(
      labelText: _label(app, f),
      errorText: _error(app, f),
      border: const OutlineInputBorder(),
    );
    switch (f.type) {
      case 'select':
        return DropdownButtonFormField<String?>(
          key: Key('field-${f.id}'),
          initialValue: f.options.contains(value) ? value as String : null,
          isExpanded: true,
          decoration: decoration,
          items: [
            DropdownMenuItem(value: null, child: Text(app.t('form.choose'))),
            for (final o in f.options)
              DropdownMenuItem(
                value: o,
                child: Text(f.optionLabel(app.strings, o)),
              ),
          ],
          onChanged: (v) => _set(f.id, v),
        );
      case 'boolean':
        return SwitchListTile(
          key: Key('field-${f.id}'),
          contentPadding: EdgeInsets.zero,
          title: Text(_label(app, f)),
          subtitle: _error(app, f) == null ? null : Text(_error(app, f)!),
          value: value == true,
          onChanged: (v) => _set(f.id, v ? true : null),
        );
      case 'date':
      case 'time':
        return InkWell(
          key: Key('field-${f.id}'),
          onTap: () => f.type == 'date' ? _pickDate(f) : _pickTime(f),
          child: InputDecorator(
            decoration: decoration.copyWith(
              suffixIcon: Icon(
                f.type == 'date'
                    ? Icons.calendar_today_outlined
                    : Icons.schedule,
              ),
            ),
            isEmpty: value == null,
            child: Text(value == null ? '' : f.display(app.strings, value)),
          ),
        );
      default:
        return TextFormField(
          key: Key('field-${f.id}'),
          initialValue: value == null ? '' : f.display(app.strings, value),
          decoration: decoration,
          maxLength: f.type == 'textarea' ? f.effectiveMaxLength : null,
          maxLines: f.type == 'textarea' ? 4 : 1,
          minLines: 1,
          keyboardType: switch (f.type) {
            'number' => const TextInputType.numberWithOptions(decimal: true),
            'phone' => TextInputType.phone,
            'textarea' => TextInputType.multiline,
            _ => TextInputType.text,
          },
          onChanged: (s) {
            final t = s.trim();
            _set(
              f.id,
              f.type == 'number'
                  ? (num.tryParse(t)?.toDouble() ?? (t.isEmpty ? null : t))
                  : t,
            );
          },
        );
    }
  }

  Future<void> _pickDate(FormFieldDef f) async {
    final now = DateTime.now();
    final current = DateTime.tryParse('${_b.data[f.id] ?? ''}');
    final d = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year - 25),
      firstDate: DateTime(1930),
      lastDate: now,
    );
    if (d == null) return;
    String two(int n) => n.toString().padLeft(2, '0');
    _set(f.id, '${d.year}-${two(d.month)}-${two(d.day)}');
  }

  Future<void> _pickTime(FormFieldDef f) async {
    final parts = '${_b.data[f.id] ?? ''}'.split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: parts.length == 2
          ? TimeOfDay(
              hour: int.tryParse(parts[0]) ?? 6,
              minute: int.tryParse(parts[1]) ?? 0,
            )
          : const TimeOfDay(hour: 6, minute: 0),
    );
    if (t == null) return;
    String two(int n) => n.toString().padLeft(2, '0');
    _set(f.id, '${two(t.hour)}:${two(t.minute)}');
  }
}

/// Shows [bar] at once, replacing any message still on screen.
void _toast(ScaffoldMessengerState m, SnackBar bar) => m
  ..hideCurrentSnackBar()
  ..showSnackBar(bar);

/// Whether [b] starts like a JPEG or PNG file, the only formats the server takes.
bool isJpegOrPng(Uint8List b) =>
    (b.length > 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) ||
    (b.length > 8 &&
        b[0] == 0x89 &&
        b[1] == 0x50 &&
        b[2] == 0x4E &&
        b[3] == 0x47);

String photoContentType(Uint8List b) =>
    b[0] == 0x89 ? 'image/png' : 'image/jpeg';
