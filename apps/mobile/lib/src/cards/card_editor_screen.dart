import 'package:bappa_core/bappa_core.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';

import '../app_state.dart';
import '../biodata/biodata_editor_screen.dart' show isJpegOrPng, maxPhotoBytes;
import '../ui/share.dart';
import '../ui/widgets.dart';
import 'card_sheet.dart';

/// Fields remembered on the phone, so the next card is quicker to make.
const rememberedFields = {'from_name', 'host_names', 'venue', 'contact_phone'};

/// Makes one card: a live preview on top, design and text below, then share.
/// No login: cards are drawn and shared on the phone and never uploaded.
class CardEditorScreen extends StatefulWidget {
  const CardEditorScreen({super.key, required this.occasion, this.picker});

  final CardOccasion occasion;

  /// Replaceable in tests.
  final ImagePicker? picker;

  @override
  State<CardEditorScreen> createState() => _CardEditorScreenState();
}

class _CardEditorScreenState extends State<CardEditorScreen> {
  final _sheetKey = GlobalKey();
  final _data = <String, Object?>{};
  final _controllers = <String, TextEditingController>{};
  final _fieldKeys = <String, GlobalKey>{};
  FormSchema? _schema;
  bool _schemaFailed = false;
  Map<String, String> _errors = {};
  late String _design;
  CardFormat _format = CardFormat.post;

  /// Kept in memory only: the photo leaves the phone only inside the shared card.
  Uint8List? _photo;
  bool _busy = false;
  bool _started = false;

  CardOccasion get o => widget.occasion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final app = AppScope.read(context);
    final designs = app.cardCatalog?.designsFor(o) ?? const [];
    _design = designs.isEmpty ? '' : designs.first.key;
    _format =
        CardFormat.values.asNameMap()[app.prefs.getString('card.format')] ??
        CardFormat.post;
    for (final id in rememberedFields) {
      final v = app.prefs.getString('card.remember.$id');
      if (v != null && v.isNotEmpty) _data[id] = v;
    }
    if (o.messageKeys.isNotEmpty) _data['message'] = app.t(o.messageKeys.first);
    _loadSchema();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadSchema() async {
    setState(() => _schemaFailed = false);
    try {
      final s = await AppScope.read(context).formFor(o.form);
      if (mounted) setState(() => _schema = s);
    } catch (_) {
      if (mounted) setState(() => _schemaFailed = true);
    }
  }

  TextEditingController _controller(String id) => _controllers.putIfAbsent(
    id,
    () => TextEditingController(text: '${_data[id] ?? ''}'),
  );

  void _set(String id, Object? v) => setState(() {
    if (v == null || (v is String && v.trim().isEmpty)) {
      _data.remove(id);
    } else {
      _data[id] = v;
    }
    _errors.remove(id);
  });

  void _setFormat(CardFormat f) {
    setState(() => _format = f);
    AppScope.read(context).prefs.setString('card.format', f.name);
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final picker = widget.picker ?? ImagePicker();
    final file = await picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!isJpegOrPng(bytes) || bytes.length > maxPhotoBytes) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(app.t('form.invalid'))));
      return;
    }
    if (mounted) setState(() => _photo = bytes);
  }

  void _useMessage(String text) {
    _controller('message').text = text;
    _set('message', text);
  }

  Future<void> _share({required bool pdf}) async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final errs = _schema?.validate(_data) ?? const {};
    if (errs.isNotEmpty) {
      setState(() => _errors = errs);
      // Bring the first field with an error into view.
      final first = _schema!.fields.firstWhere((f) => errs.containsKey(f.id));
      final ctx = _fieldKeys[first.id]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          alignment: 0.3,
        );
      }
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(app.t('card.fill_required'))));
      return;
    }
    for (final id in rememberedFields) {
      final v = '${_data[id] ?? ''}'.trim();
      v.isEmpty
          ? await app.prefs.remove('card.remember.$id')
          : await app.prefs.setString('card.remember.$id', v);
    }
    setState(() => _busy = true);
    try {
      final png = await capturePng(_sheetKey, pixelRatio: 2);
      if (!mounted) return;
      await sharePng(
        context,
        png,
        name: fileBase('card', app.t(o.nameKey)),
        text: app.t(o.titleKey),
        pdf: pdf,
        pageFormat: PdfPageFormat(_format.size.width, _format.size.height),
      );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('common.error'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final catalog = app.cardCatalog;
    final designs = catalog?.designsFor(o) ?? const <CardDesign>[];
    final design = designs.where((d) => d.key == _design).firstOrNull;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(app.t(o.nameKey))),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              if (o.isInvite) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy || _schema == null
                        ? null
                        : () => _share(pdf: true),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(app.t('card.share_pdf')),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  key: const Key('card-share'),
                  onPressed: _busy || _schema == null
                      ? null
                      : () => _share(pdf: false),
                  icon: _busy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.share_rounded),
                  label: Text(app.t('card.share')),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          // The card itself, updating as the user types.
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: _format == CardFormat.status ? 360 : 300,
            width: double.infinity,
            color: scheme.surfaceContainer,
            padding: const EdgeInsets.all(12),
            child: design == null
                ? const SizedBox.shrink()
                : FittedBox(
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        boxShadow: [
                          BoxShadow(blurRadius: 18, color: Color(0x40000000)),
                        ],
                      ),
                      child: RepaintBoundary(
                        key: _sheetKey,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: CardSheet(
                            key: ValueKey(design.key),
                            occasion: o,
                            design: design,
                            data: Map.of(_data),
                            strings: app.strings,
                            format: _format,
                            photo: _photo,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
          Expanded(
            // A short form: built in full so errors can be scrolled to.
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 14),
                  SegmentedButton<CardFormat>(
                    key: const Key('card-format'),
                    showSelectedIcon: false,
                    segments: [
                      for (final f in CardFormat.values)
                        ButtonSegment(
                          value: f,
                          label: Text(app.t(f.labelKey)),
                          icon: Icon(
                            f == CardFormat.post
                                ? Icons.crop_portrait_rounded
                                : Icons.smartphone_rounded,
                          ),
                        ),
                    ],
                    selected: {_format},
                    onSelectionChanged: (v) => _setFormat(v.first),
                  ),
                  SectionHeader(
                    app.t('card.design'),
                    padding: const EdgeInsets.only(top: 16, bottom: 10),
                  ),
                  SizedBox(
                    height: 76,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final d in designs) _designSwatch(app, d),
                      ],
                    ),
                  ),
                  if (design?.layout == 'photo') _photoRow(app),
                  if (o.messageKeys.isNotEmpty) ...[
                    SectionHeader(
                      app.t('card.message_ideas'),
                      padding: const EdgeInsets.only(top: 20, bottom: 10),
                    ),
                    for (final k in o.messageKeys)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _MessageIdea(
                          text: app.t(k),
                          selected: _data['message'] == app.t(k),
                          onTap: () => _useMessage(app.t(k)),
                        ),
                      ),
                  ],
                  SectionHeader(
                    app.t('card.details'),
                    padding: const EdgeInsets.only(top: 20, bottom: 6),
                  ),
                  if (_schemaFailed)
                    OutlinedButton(
                      onPressed: _loadSchema,
                      child: Text(app.t('common.retry')),
                    )
                  else if (_schema == null)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    for (final f in _schema!.fields)
                      Padding(
                        key: _fieldKeys.putIfAbsent(f.id, GlobalKey.new),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: _field(app, f),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _photoRow(AppState app) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                key: const Key('card-photo'),
                onPressed: () => _pickPhoto(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(
                  app.t(
                    _photo == null ? 'card.photo_add' : 'card.photo_change',
                  ),
                ),
              ),
              if (!kIsWeb)
                IconButton.filledTonal(
                  onPressed: () => _pickPhoto(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                ),
              if (_photo != null)
                TextButton.icon(
                  onPressed: () => setState(() => _photo = null),
                  icon: const Icon(Icons.close_rounded),
                  label: Text(app.t('card.photo_remove')),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            app.t('card.photo_hint'),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _designSwatch(AppState app, CardDesign d) {
    final selected = d.key == _design;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Pressable(
        onTap: () => setState(() => _design = d.key),
        child: Column(
          children: [
            AnimatedContainer(
              key: Key('design-${d.key}'),
              duration: const Duration(milliseconds: 200),
              width: 52,
              height: 52,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? scheme.primary : Colors.transparent,
                  width: 2.5,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(
                    colors: [
                      Color(d.color('background')),
                      Color(d.color('primary')),
                      Color(d.color('accent')),
                      Color(d.color('background')),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              app.t(d.nameKey),
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }

  String _label(AppState app, FormFieldDef f) =>
      f.required ? '${app.t(f.labelKey)} *' : app.t(f.labelKey);

  Widget _field(AppState app, FormFieldDef f) {
    final error = _errors[f.id] == null ? null : app.t('form.${_errors[f.id]}');
    final decoration = InputDecoration(
      labelText: _label(app, f),
      errorText: error,
    );
    final value = _data[f.id];
    switch (f.type) {
      case 'date':
      case 'time':
        return InkWell(
          key: Key('field-${f.id}'),
          borderRadius: BorderRadius.circular(16),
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
      case 'select':
        return DropdownButtonFormField<String?>(
          key: Key('field-${f.id}'),
          initialValue: f.options.contains(value) ? value as String : null,
          isExpanded: true,
          decoration: decoration,
          items: [
            DropdownMenuItem(value: null, child: Text(app.t('form.choose'))),
            for (final opt in f.options)
              DropdownMenuItem(
                value: opt,
                child: Text(f.optionLabel(app.strings, opt)),
              ),
          ],
          onChanged: (v) => _set(f.id, v),
        );
      default:
        return TextField(
          key: Key('field-${f.id}'),
          controller: _controller(f.id),
          decoration: decoration,
          maxLength: f.type == 'textarea' ? f.effectiveMaxLength : null,
          maxLines: f.type == 'textarea' ? 3 : 1,
          minLines: 1,
          keyboardType: switch (f.type) {
            'phone' => TextInputType.phone,
            'number' => const TextInputType.numberWithOptions(decimal: true),
            'textarea' => TextInputType.multiline,
            _ => TextInputType.text,
          },
          onChanged: (s) => _set(f.id, s),
        );
    }
  }

  Future<void> _pickDate(FormFieldDef f) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = DateTime.tryParse('${_data[f.id] ?? ''}');
    final d = await showDatePicker(
      context: context,
      initialDate: current ?? today,
      firstDate: today.subtract(const Duration(days: 30)),
      lastDate: today.add(const Duration(days: 730)),
    );
    if (d == null) return;
    String two(int n) => n.toString().padLeft(2, '0');
    _set(f.id, '${d.year}-${two(d.month)}-${two(d.day)}');
  }

  Future<void> _pickTime(FormFieldDef f) async {
    final parts = '${_data[f.id] ?? ''}'.split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: parts.length == 2
          ? TimeOfDay(
              hour: int.tryParse(parts[0]) ?? 18,
              minute: int.tryParse(parts[1]) ?? 0,
            )
          : const TimeOfDay(hour: 18, minute: 0),
    );
    if (t == null) return;
    String two(int n) => n.toString().padLeft(2, '0');
    _set(f.id, '${two(t.hour)}:${two(t.minute)}');
  }
}

class _MessageIdea extends StatelessWidget {
  const _MessageIdea({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: 0.1)
              : scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? scheme.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.format_quote_rounded,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }
}
