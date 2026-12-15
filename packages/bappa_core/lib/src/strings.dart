/// UI strings for one language, as served by `GET /v1/i18n/{lang}`.
///
/// The server has already merged the fallback chain (for example mr → hi → en),
/// so a key missing here is missing in every language. It is shown as the key
/// itself so translators can spot it.
class Strings {
  Strings(this.lang, Map<String, String> values, {this.version = ''})
    : _values = Map.unmodifiable(values);

  /// An empty bundle, used before the first download finishes.
  Strings.empty() : this('en', const {});

  factory Strings.fromJson(Map<String, dynamic> json) => Strings(
    json['lang'] as String,
    (json['strings'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, v as String),
    ),
    version: json['version'] as String? ?? '',
  );

  final String lang;
  final String version;
  final Map<String, String> _values;

  Map<String, dynamic> toJson() => {
    'lang': lang,
    'version': version,
    'strings': _values,
  };

  bool has(String key) => _values.containsKey(key);

  /// Looks up [key] and fills `{name}` placeholders from [vars].
  ///
  /// With [count], tries `key.one` (when count is 1) or `key.other` first,
  /// and makes `{count}` available to the template.
  String t(String key, {Map<String, Object?> vars = const {}, int? count}) {
    String? template;
    if (count != null) {
      template =
          (count == 1 ? _values['$key.one'] : null) ?? _values['$key.other'];
      vars = {'count': count, ...vars};
    }
    template ??= _values[key];
    if (template == null) return key;
    return template.replaceAllMapped(_placeholder, (m) {
      final name = m.group(1)!;
      return vars.containsKey(name) ? '${vars[name]}' : m.group(0)!;
    });
  }

  static final _placeholder = RegExp(r'\{([a-zA-Z0-9_]+)\}');
}
