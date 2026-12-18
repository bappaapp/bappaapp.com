import 'dart:typed_data';

import 'package:bappa_core/bappa_core.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../screens/login_screen.dart';
import '../ui/share.dart';
import '../ui/widgets.dart';
import 'biodata_design_step.dart';
import 'biodata_sheet.dart';

/// Largest photo the server accepts.
const maxPhotoBytes = 2 << 20;

/// The biodata maker, as a row of short steps:
///
/// 1. **Details**, one step per form section (personal, horoscope, family…),
///    so the user never faces the whole form at once. Next checks only the
///    section on screen. The last section checks everything and saves the
///    biodata to the server. A draft can be saved at any point.
/// 2. **Style**: a page of full-size previews of every design, drawn with
///    the user's own details; swipe between them. Locked designs show a lock.
/// 3. **Share**: as an image or a PDF.
///
/// A bar at the top shows which step the user is on. The form comes from the
/// server config (`form.<field set>`), so admins can add fields and sections
/// without an app release.
class BiodataEditorScreen extends StatefulWidget {
  const BiodataEditorScreen({super.key, this.biodata, this.picker});

  final Biodata? biodata;

  /// Replaceable in tests.
  final ImagePicker? picker;

  @override
  State<BiodataEditorScreen> createState() => _BiodataEditorScreenState();
}

enum _Stage { details, style, share }

class _BiodataEditorScreenState extends State<BiodataEditorScreen> {
  final _sheetKey = GlobalKey();
  late Biodata _b;
  FormSchema? _schema;
  bool _schemaFailed = false;
  Map<String, String> _errors = {};
  _Stage _stage = _Stage.details;

  /// The form section on screen while on [_Stage.details].
  int _section = 0;

  /// The design in view on the style page.
  String? _viewed;

  /// Bumped when the form must be rebuilt from [_b], e.g. after a field set
  /// change, so text fields pick up their values again.
  int _formVersion = 0;

  Uint8List? _photo;
  bool _photoChanged = false;
  bool _saving = false;
  bool _sharing = false;

  /// Saved at least once while open: the list reloads when this screen closes.
  bool _saved = false;

  /// Changes not yet saved.
  bool _dirty = false;
  bool _started = false;

  Future<(Strings, Strings?)>? _strings;
  (Strings, Strings?)? _loadedStrings;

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
    // A finished biodata opens ready to share; a draft at the start.
    if (existing != null && existing.isReady) _stage = _Stage.share;
    _loadSchema();
    _loadStrings();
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
      if (mounted) {
        setState(() {
          _schema = s;
          _section = _section.clamp(0, _sectionCount - 1);
        });
      }
    } catch (_) {
      if (mounted) setState(() => _schemaFailed = true);
    }
  }

  /// Loads the strings the sheet is printed in, which follow the biodata's
  /// own languages rather than the app's.
  void _loadStrings() {
    final app = AppScope.read(context);
    final lang = _b.lang, second = _b.secondLang;
    final f = () async {
      final first = await app.stringsFor(lang);
      final other = second == null ? null : await app.stringsFor(second);
      return (first, other);
    }();
    _strings = f;
    f.then((v) {
      if (mounted && identical(_strings, f)) setState(() => _loadedStrings = v);
    }, onError: (_) {});
  }

  /// Form sections, at least one so the first step exists while loading.
  int get _sectionCount {
    final n = _schema?.sections.length ?? 0;
    return n == 0 ? 1 : n;
  }

  bool get _lastSection => _section >= _sectionCount - 1;

  /// The step on screen, counting every form section, then style and share.
  int get _stepIndex => switch (_stage) {
    _Stage.details => _section,
    _Stage.style => _sectionCount,
    _Stage.share => _sectionCount + 1,
  };

  void _set(String id, Object? v) => setState(() {
    if (v == null || (v is String && v.isEmpty)) {
      _b.data.remove(id);
    } else {
      _b.data[id] = v;
    }
    _errors.remove(id);
    _dirty = true;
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
      _dirty = true;
    });
  }

  void _fixFieldsToast() => _toast(
    ScaffoldMessenger.of(context),
    SnackBar(content: Text(AppScope.read(context).t('biodata.fix_fields'))),
  );

  /// Checks the details; a draft only needs well-formed values.
  bool _validate({required bool complete}) {
    final all = _schema!.validate(_b.data);
    final errs = complete
        ? all
        : {
            for (final e in all.entries)
              if (e.value != 'required') e.key: e.value,
          };
    setState(() => _errors = errs);
    if (errs.isNotEmpty) _fixFieldsToast();
    return errs.isEmpty;
  }

  /// Checks only the fields of the section on screen.
  bool _validateSection() {
    final ids = {for (final f in _schema!.sections[_section].$2) f.id};
    final errs = {
      for (final e in _schema!.validate(_b.data).entries)
        if (ids.contains(e.key)) e.key: e.value,
    };
    setState(() => _errors = errs);
    if (errs.isNotEmpty) _fixFieldsToast();
    return errs.isEmpty;
  }

  /// The first section holding one of [_errors], to send the user back to.
  int? _sectionWithError() {
    final sections = _schema!.sections;
    for (var i = 0; i < sections.length; i++) {
      if (sections[i].$2.any((f) => _errors.containsKey(f.id))) return i;
    }
    return null;
  }

  /// Saves to the server as [status]. Returns whether it worked.
  Future<bool> _persist(String status) async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!await ensureLoggedIn(context)) return false;
    setState(() => _saving = true);
    try {
      _b.status = status;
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
      _b
        ..id = saved.id
        ..updatedAt = saved.updatedAt
        ..status = saved.status
        ..hasPhoto = _photo != null;
      _saved = true;
      _dirty = false;
      return true;
    } on ApiException catch (e) {
      final msg = switch (e.status) {
        409 => app.t('biodata.limit'),
        403 when e.code == 'premium_required' => app.t('biodata.premium'),
        422 => app.t('biodata.fix_fields'),
        _ => app.t('common.error'),
      };
      if (e.status == 401) await app.signOut();
      setState(() {
        _errors = e.fields;
        // Field problems are fixed on the details steps.
        if (e.fields.isNotEmpty) {
          _stage = _Stage.details;
          _section = _sectionWithError() ?? _section;
        }
      });
      _toast(messenger, SnackBar(content: Text(msg)));
      return false;
    } catch (_) {
      _toast(messenger, SnackBar(content: Text(app.t('common.error'))));
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Status to save in without changing step: a finished biodata stays
  /// finished while it is still complete, anything else is a draft.
  String get _keepStatus => _b.isReady && _schema!.validate(_b.data).isEmpty
      ? Biodata.ready
      : Biodata.draft;

  Future<void> _saveDraft() async {
    if (_schema == null || !_validate(complete: false)) return;
    final messenger = ScaffoldMessenger.of(context);
    final app = AppScope.read(context);
    final status = _keepStatus;
    if (await _persist(status)) {
      _toast(
        messenger,
        SnackBar(
          content: Text(
            app.t(
              status == Biodata.draft ? 'biodata.draft_saved' : 'biodata.saved',
            ),
          ),
        ),
      );
    }
  }

  /// Next on a details step: on to the next section, or after the last one,
  /// with everything filled in, save to the server and pick a style.
  Future<void> _next() async {
    if (_schema == null) return;
    if (!_lastSection) {
      if (_validateSection()) setState(() => _section++);
      return;
    }
    if (!_validate(complete: true)) {
      setState(() => _section = _sectionWithError() ?? _section);
      return;
    }
    final needsSave = _dirty || !_b.isReady || _b.id == null;
    if (needsSave && !await _persist(Biodata.ready)) return;
    if (mounted) {
      setState(() {
        _stage = _Stage.style;
        _viewed = _b.template;
      });
    }
  }

  /// Keeps the design in view and moves on to sharing.
  Future<void> _useStyle() async {
    final app = AppScope.read(context);
    final t = app.biodataCatalog?.template(_viewed ?? _b.template);
    if (t == null || t.premium) return;
    if (t.key != _b.template) {
      _b.template = t.key;
      _dirty = true;
    }
    if (_dirty && !await _persist(Biodata.ready)) return;
    if (mounted) setState(() => _stage = _Stage.share);
  }

  /// Taps on the step bar: back to any earlier step. A finished biodata with
  /// nothing unsaved can also jump ahead.
  void _goTo(int i) {
    final s = _sectionCount;
    final canJump = _b.isReady && !_dirty && _schema != null;
    if (i >= _stepIndex && !canJump) return;
    setState(() {
      if (i < s) {
        _stage = _Stage.details;
        _section = i;
      } else if (i == s) {
        _stage = _Stage.style;
        _viewed = _b.template;
      } else {
        _stage = _Stage.share;
      }
    });
  }

  void _setLang(String lang, String? second) {
    setState(() {
      _b.lang = lang;
      _b.secondLang = second == lang ? null : second;
      _dirty = true;
      _loadedStrings = null;
    });
    _loadStrings();
  }

  Future<void> _share({required bool pdf}) async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sharing = true);
    try {
      final png = await capturePng(_sheetKey);
      if (!mounted) return;
      await sharePng(
        context,
        png,
        name: fileBase('biodata', _b.name),
        text: _b.name,
        pdf: pdf,
      );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('common.error'))));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  /// Back steps through the form and from style to details; elsewhere it
  /// leaves, offering to keep unsaved changes as a draft.
  Future<void> _back() async {
    if (_stage == _Stage.style) {
      setState(() {
        _stage = _Stage.details;
        _section = _sectionCount - 1;
      });
      return;
    }
    if (_stage == _Stage.details && _section > 0) {
      setState(() => _section--);
      return;
    }
    final nav = Navigator.of(context);
    if (_dirty && _schema != null) {
      final app = AppScope.read(context);
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(app.t('biodata.leave_title')),
          content: Text(app.t('biodata.leave_body')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'discard'),
              child: Text(app.t('biodata.discard')),
            ),
            FilledButton(
              key: const Key('leave-save'),
              onPressed: () => Navigator.pop(ctx, 'save'),
              child: Text(app.t('biodata.save_draft')),
            ),
          ],
        ),
      );
      if (choice == null) return;
      if (choice == 'save') {
        if (!_validate(complete: false) || !await _persist(_keepStatus)) {
          return;
        }
      }
    }
    nav.pop(_saved);
  }

  List<String> _stepLabels(AppState app) => [
    if (_schema == null || _schema!.sections.isEmpty)
      app.t('biodata.step.details')
    else
      for (final (section, _) in _schema!.sections)
        section == null ? app.t('biodata.step.details') : app.t(section),
    app.t('biodata.step.style'),
    app.t('biodata.step.share'),
  ];

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: _back),
          actions: [
            // Saving is always at hand while filling in details.
            if (_stage == _Stage.details)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: TextButton.icon(
                  key: const Key('biodata-save'),
                  onPressed: _schema != null && !_saving ? _saveDraft : null,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined, size: 20),
                  label: Text(
                    app.t(_b.isReady ? 'biodata.save' : 'biodata.save_draft'),
                  ),
                ),
              ),
          ],
          title: Text(
            _b.name.isNotEmpty
                ? _b.name
                : app.t(
                    widget.biodata == null ? 'biodata.new' : 'biodata.edit',
                  ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(46),
            child: StepProgress(
              step: _stepIndex,
              labels: _stepLabels(app),
              stepOf: (n, total) =>
                  app.t('biodata.step_of', vars: {'n': n, 'total': total}),
              onTap: _goTo,
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: _actions(app),
          ),
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: switch (_stage) {
            _Stage.details => _details(app),
            _Stage.style => _style(),
            _Stage.share => _shareView(app),
          },
        ),
      ),
    );
  }

  Widget _busy(Widget label) => _saving
      ? const SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : label;

  Widget _actions(AppState app) {
    final ready = _schema != null && !_saving;
    switch (_stage) {
      case _Stage.details:
        return Row(
          children: [
            if (_section > 0) ...[
              Expanded(
                child: OutlinedButton(
                  key: const Key('biodata-prev'),
                  onPressed: _saving ? null : () => setState(() => _section--),
                  child: Text(app.t('biodata.back')),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                key: const Key('biodata-next'),
                onPressed: ready ? _next : null,
                iconAlignment: IconAlignment.end,
                icon: Icon(
                  _lastSection
                      ? Icons.check_rounded
                      : Icons.arrow_forward_rounded,
                ),
                label: _busy(
                  Text(
                    app.t(
                      _lastSection ? 'biodata.save_continue' : 'biodata.next',
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      case _Stage.style:
        final t = app.biodataCatalog?.template(_viewed ?? _b.template);
        final locked = t?.premium ?? false;
        return FilledButton.icon(
          key: const Key('biodata-finish'),
          onPressed: ready && !locked ? _useStyle : null,
          icon: Icon(locked ? Icons.lock_rounded : Icons.check_rounded),
          label: _busy(
            Text(app.t(locked ? 'biodata.premium' : 'biodata.use_style')),
          ),
        );
      case _Stage.share:
        return Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                key: const Key('biodata-share-image'),
                onPressed: _sharing ? null : () => _share(pdf: false),
                icon: const Icon(Icons.image_outlined),
                label: Text(app.t('biodata.share_image')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _sharing ? null : () => _share(pdf: true),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(app.t('biodata.share_pdf')),
              ),
            ),
          ],
        );
    }
  }

  Widget _details(AppState app) {
    final catalog = app.biodataCatalog;
    final first = _section == 0;
    return ListView(
      key: ValueKey('details-$_formVersion-$_section'),
      padding: const EdgeInsets.all(16),
      children: [
        if (first && catalog != null && catalog.fieldSets.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DropdownButtonFormField<String>(
              key: ValueKey('fieldset=${_b.fieldSet}'),
              initialValue: _b.fieldSet,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: app.t('biodata.field_set'),
              ),
              items: [
                for (final f in catalog.fieldSets)
                  DropdownMenuItem(value: f.key, child: Text(app.t(f.nameKey))),
              ],
              onChanged: (v) {
                if (v == null || v == _b.fieldSet) return;
                setState(() {
                  _b.fieldSet = v;
                  _dirty = true;
                  _formVersion++;
                  _section = 0;
                });
                _loadSchema();
              },
            ),
          ),
        if (first) _photoRow(app),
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
        else if (_schema!.sections.isNotEmpty)
          ..._sectionFields(app, _schema!, _section),
      ],
    );
  }

  Widget _style() => _schema == null
      ? const Center(child: CircularProgressIndicator())
      : BiodataStylePage(
          key: const ValueKey('style'),
          biodata: _b,
          schema: _schema!,
          strings: _loadedStrings,
          photo: _photo,
          initial: _viewed ?? _b.template,
          onViewed: (t) => setState(() => _viewed = t.key),
          onHeader: (h) => setState(() {
            _b.header = h;
            _dirty = true;
          }),
          onLang: (l) => _setLang(l, _b.secondLang),
          onSecondLang: (l) => _setLang(_b.lang, l),
        );

  Widget _shareView(AppState app) {
    final catalog = app.biodataCatalog;
    final s = _loadedStrings;
    final scheme = Theme.of(context).colorScheme;
    if (catalog == null || _schema == null || s == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      key: const ValueKey('share'),
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(Icons.check_circle_rounded, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  app.t('biodata.ready'),
                  style: TextStyle(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: InteractiveViewer(
            maxScale: 4,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FittedBox(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      boxShadow: [
                        BoxShadow(blurRadius: 16, color: Color(0x33000000)),
                      ],
                    ),
                    child: RepaintBoundary(
                      key: _sheetKey,
                      child: BiodataSheet(
                        biodata: _b,
                        schema: _schema!,
                        template: catalog.template(_b.template),
                        header: catalog.header(_b.header),
                        strings: s.$1,
                        second: s.$2,
                        photo: _photo,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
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
                  _dirty = true;
                }),
                child: Text(app.t('biodata.photo_remove')),
              ),
          ],
        ),
      ),
    ],
  );

  /// The fields of section [i], with its heading.
  List<Widget> _sectionFields(AppState app, FormSchema schema, int i) {
    final (section, fields) = schema.sections[i];
    return [
      if (section != null)
        SectionHeader(
          app.t(section),
          padding: const EdgeInsets.only(top: 16, bottom: 6),
        ),
      for (final f in fields)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: _field(app, f),
        ),
    ];
  }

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

/// Where the user is in the biodata maker: "Step 2 of 7" with the step's
/// name, over a segmented bar with one segment per step. Finished segments
/// are filled; tapping one goes back to it.
class StepProgress extends StatelessWidget {
  const StepProgress({
    super.key,
    required this.step,
    required this.labels,
    required this.stepOf,
    required this.onTap,
  });

  final int step;
  final List<String> labels;
  final String Function(int n, int total) stepOf;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final current = step.clamp(0, labels.length - 1);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                stepOf(current + 1, labels.length),
                key: const Key('step-of'),
                style: text.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  labels[current],
                  key: const Key('step-label'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: text.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == current,
                    label: labels[i],
                    child: GestureDetector(
                      key: Key('step-$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 6,
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          height: i == current ? 6 : 4,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            color: i <= current
                                ? scheme.primary
                                : scheme.outlineVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
