import 'models.dart';
import 'strings.dart';

List<T> _list<T>(Object? v, T Function(Map<String, dynamic>) f) =>
    (v as List? ?? const []).map((e) => f(e as Map<String, dynamic>)).toList();

/// One input of a server-defined form (`GET /v1/forms/{key}`).
class FormFieldDef {
  const FormFieldDef({
    required this.id,
    required this.type,
    required this.labelKey,
    this.sectionKey,
    this.required = false,
    this.options = const [],
    this.optionLabelPrefix,
    this.maxLength,
  });

  factory FormFieldDef.fromJson(Map<String, dynamic> j) => FormFieldDef(
    id: j['id'] as String,
    type: j['type'] as String,
    labelKey: j['label_key'] as String,
    sectionKey: j['section_key'] as String?,
    required: j['required'] as bool? ?? false,
    options: (j['options'] as List? ?? const []).cast<String>(),
    optionLabelPrefix: j['option_label_prefix'] as String?,
    maxLength: j['max_length'] as int?,
  );

  final String id, type, labelKey;
  final String? sectionKey, optionLabelPrefix;
  final bool required;
  final List<String> options;
  final int? maxLength;

  int get effectiveMaxLength => maxLength ?? (type == 'textarea' ? 2000 : 200);

  /// The label of [option] in [s], from `<prefix>.<option>` when a prefix is set.
  String optionLabel(Strings s, String option) =>
      optionLabelPrefix == null ? option : s.t('$optionLabelPrefix.$option');

  /// How a stored value reads on the biodata, in the language of [s].
  String display(Strings s, Object? value) {
    if (value == null) return '';
    return switch (type) {
      'select' => optionLabel(s, '$value'),
      'number' =>
        value is num && value == value.roundToDouble()
            ? '${value.toInt()}'
            : '$value',
      'date' => _formatDate('$value'),
      'boolean' => value == true ? '✓' : '',
      _ => '$value',
    };
  }

  static String _formatDate(String iso) {
    final d = DateTime.tryParse(iso);
    return d == null ? iso : formatDate(d);
  }

  /// Dates as Indians write them: dd-mm-yyyy.
  static String formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}-${two(d.month)}-${d.year}';
  }
}

class FormSchema {
  const FormSchema(this.fields);

  factory FormSchema.fromJson(Map<String, dynamic> j) =>
      FormSchema(_list(j['fields'], FormFieldDef.fromJson));

  final List<FormFieldDef> fields;

  /// Consecutive fields grouped by section key, in order.
  List<(String?, List<FormFieldDef>)> get sections {
    final out = <(String?, List<FormFieldDef>)>[];
    for (final f in fields) {
      if (out.isEmpty || out.last.$1 != f.sectionKey) {
        out.add((f.sectionKey, [f]));
      } else {
        out.last.$2.add(f);
      }
    }
    return out;
  }

  /// Client-side check with the same rules as the server, so most mistakes
  /// show before saving. Returns field id → error code.
  Map<String, String> validate(Map<String, Object?> data) {
    final errs = <String, String>{};
    for (final f in fields) {
      final v = data[f.id];
      final empty = v == null || (v is String && v.trim().isEmpty);
      if (empty) {
        if (f.required) errs[f.id] = 'required';
        continue;
      }
      if (v is String && v.runes.length > f.effectiveMaxLength) {
        errs[f.id] = 'too_long';
        continue;
      }
      final ok = switch (f.type) {
        'number' => v is num && v >= 0,
        'date' =>
          v is String &&
              RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v) &&
              DateTime.tryParse(v) != null,
        'time' =>
          v is String && RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(v),
        'phone' =>
          v is String && RegExp(r'^\+?[0-9][0-9 -]{6,18}$').hasMatch(v),
        'select' => f.options.contains(v),
        _ => true,
      };
      if (!ok) errs[f.id] = 'invalid';
    }
    return errs;
  }
}

class BiodataFieldSet {
  const BiodataFieldSet({
    required this.key,
    required this.form,
    required this.nameKey,
  });

  factory BiodataFieldSet.fromJson(Map<String, dynamic> j) => BiodataFieldSet(
    key: j['key'] as String,
    form: j['form'] as String,
    nameKey: j['name_key'] as String,
  );

  final String key, form, nameKey;
}

/// A design: one of the layouts the app draws, plus colours as #RRGGBB.
class BiodataTemplate {
  const BiodataTemplate({
    required this.key,
    required this.layout,
    required this.nameKey,
    required this.colors,
    this.premium = false,
  });

  factory BiodataTemplate.fromJson(Map<String, dynamic> j) => BiodataTemplate(
    key: j['key'] as String,
    layout: j['layout'] as String,
    nameKey: j['name_key'] as String,
    premium: j['premium'] as bool? ?? false,
    colors: (j['colors'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, v as String),
    ),
  );

  final String key, layout, nameKey;
  final bool premium;
  final Map<String, String> colors;

  /// A colour as an ARGB int, for Flutter's Color().
  int color(String name, {int fallback = 0xFF000000}) {
    final hex = colors[name];
    if (hex == null || hex.length != 7) return fallback;
    return int.tryParse('FF${hex.substring(1)}', radix: 16) ?? fallback;
  }
}

class BiodataHeader {
  const BiodataHeader({
    required this.key,
    required this.labelKey,
    this.textKey,
    this.shloka = '',
  });

  factory BiodataHeader.fromJson(Map<String, dynamic> j) => BiodataHeader(
    key: j['key'] as String,
    labelKey: j['label_key'] as String,
    textKey: j['text_key'] as String?,
    shloka: j['shloka'] as String? ?? '',
  );

  final String key, labelKey, shloka;
  final String? textKey;

  /// The line printed at the top, or '' for none. The kul devta header
  /// names the family deity from the biodata, or falls back to "Shri".
  String text(Strings s, Map<String, Object?> data) {
    if (textKey == null) return '';
    if (key == 'kuldevta') {
      final name = '${data['kul_devta'] ?? ''}'.trim();
      return name.isEmpty
          ? s.t('biodata.header.shri')
          : s.t(textKey!, vars: {'name': name});
    }
    return s.t(textKey!);
  }
}

/// Field sets, designs and header lines, from the `master.biodata` config.
class BiodataCatalog {
  const BiodataCatalog({
    required this.fieldSets,
    required this.templates,
    required this.headers,
  });

  factory BiodataCatalog.fromJson(Map<String, dynamic> j) => BiodataCatalog(
    fieldSets: _list(j['field_sets'], BiodataFieldSet.fromJson),
    templates: _list(j['templates'], BiodataTemplate.fromJson),
    headers: _list(j['headers'], BiodataHeader.fromJson),
  );

  static BiodataCatalog? fromBootstrap(Bootstrap b) {
    final raw = b.master['biodata'];
    return raw is Map<String, dynamic> ? BiodataCatalog.fromJson(raw) : null;
  }

  final List<BiodataFieldSet> fieldSets;
  final List<BiodataTemplate> templates;
  final List<BiodataHeader> headers;

  BiodataTemplate template(String key) =>
      templates.firstWhere((t) => t.key == key, orElse: () => templates.first);
  BiodataHeader header(String key) =>
      headers.firstWhere((h) => h.key == key, orElse: () => headers.first);
  BiodataFieldSet fieldSet(String key) =>
      fieldSets.firstWhere((f) => f.key == key, orElse: () => fieldSets.first);
}

/// A saved biodata. [data] holds the form values by field id.
class Biodata {
  Biodata({
    this.id,
    required this.fieldSet,
    required this.template,
    required this.header,
    required this.lang,
    this.secondLang,
    Map<String, Object?>? data,
    this.hasPhoto = false,
    this.updatedAt,
    this.status = draft,
  }) : data = data ?? {};

  /// Details still being filled in; saved as often as the user likes.
  static const draft = 'draft';

  /// Finished: details complete and a design chosen.
  static const ready = 'ready';

  factory Biodata.fromJson(Map<String, dynamic> j) => Biodata(
    id: j['id'] as String?,
    fieldSet: j['field_set'] as String,
    template: j['template'] as String,
    header: j['header'] as String,
    lang: j['lang'] as String,
    secondLang: (j['second_lang'] as String?)?.isEmpty ?? true
        ? null
        : j['second_lang'] as String,
    data: Map<String, Object?>.from(j['data'] as Map? ?? const {}),
    hasPhoto: j['has_photo'] as bool? ?? false,
    // Older servers have no status; their biodatas are all complete.
    status: j['status'] as String? ?? ready,
    updatedAt: j['updated_at'] == null
        ? null
        : DateTime.parse(j['updated_at'] as String),
  );

  String? id;
  String fieldSet, template, header, lang;
  String? secondLang;
  Map<String, Object?> data;
  bool hasPhoto;
  DateTime? updatedAt;
  String status;

  bool get isReady => status == ready;

  String get name => '${data['full_name'] ?? ''}'.trim();

  /// The body for create and update calls.
  Map<String, dynamic> toInput() => {
    'field_set': fieldSet,
    'template': template,
    'header': header,
    'lang': lang,
    'second_lang': secondLang ?? '',
    'data': data,
    'status': status,
  };

  Map<String, dynamic> toJson() => {
    ...toInput(),
    'id': id,
    'has_photo': hasPhoto,
    'updated_at': updatedAt?.toIso8601String(),
  };
}
