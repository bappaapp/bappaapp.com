// JSON models for the BappaApp API. Field names follow the Go backend.

List<T> _list<T>(Object? v, T Function(Map<String, dynamic>) f) =>
    (v as List? ?? const []).map((e) => f(e as Map<String, dynamic>)).toList();

class Language {
  const Language({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.script,
    this.status = 'live',
    this.sortOrder = 0,
    this.fallback = '',
  });

  factory Language.fromJson(Map<String, dynamic> j) => Language(
    code: j['code'] as String,
    name: j['name'] as String,
    nativeName: j['native_name'] as String,
    script: j['script'] as String,
    status: j['status'] as String? ?? 'live',
    sortOrder: j['sort_order'] as int? ?? 0,
    fallback: j['fallback'] as String? ?? '',
  );

  final String code, name, nativeName, script, status, fallback;
  final int sortOrder;

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'native_name': nativeName,
    'script': script,
    'status': status,
    'sort_order': sortOrder,
    'fallback': fallback,
  };
}

/// One block of a server-driven screen. [type] picks the widget; [props]
/// configures it. Apps skip types they do not know, so new section types can
/// ship from the server before every app has updated.
class SectionConfig {
  const SectionConfig({
    required this.id,
    required this.type,
    this.flag,
    this.props = const {},
  });

  factory SectionConfig.fromJson(Map<String, dynamic> j) => SectionConfig(
    id: j['id'] as String,
    type: j['type'] as String,
    flag: j['flag'] as String?,
    props: (j['props'] as Map<String, dynamic>?) ?? const {},
  );

  final String id, type;
  final String? flag;
  final Map<String, dynamic> props;

  String? str(String key) => props[key] as String?;
  int? integer(String key) => (props[key] as num?)?.toInt();
  List<String> strings(String key) =>
      (props[key] as List? ?? const []).cast<String>();
}

class Deity {
  const Deity({
    required this.key,
    required this.nameKey,
    this.days = const [],
    this.imageUrl,
    this.sceneUrl,
  });

  factory Deity.fromJson(Map<String, dynamic> j) => Deity(
    key: j['key'] as String,
    nameKey: j['name_key'] as String,
    days: (j['days'] as List? ?? const []).cast<String>(),
    imageUrl: _url(j['image_url']),
    sceneUrl: _url(j['scene_url']),
  );

  static String? _url(Object? v) => v is String && v.isNotEmpty ? v : null;

  final String key, nameKey;
  final List<String> days;

  /// An https cut-out of the deity, shown on their aartis and stotras.
  final String? imageUrl;

  /// An https backdrop to stand the deity in.
  final String? sceneUrl;
}

/// Everything the app needs to draw itself, from `GET /v1/bootstrap`.
class Bootstrap {
  const Bootstrap({
    required this.lang,
    required this.languages,
    required this.flags,
    required this.sections,
    required this.master,
    required this.versions,
  });

  factory Bootstrap.fromJson(Map<String, dynamic> j) => Bootstrap(
    lang: j['lang'] as String,
    languages: _list(j['languages'], Language.fromJson),
    flags: (j['flags'] as Map<String, dynamic>? ?? const {}).map(
      (k, v) => MapEntry(k, v as bool),
    ),
    sections: _list(
      (j['home'] as Map<String, dynamic>?)?['sections'],
      SectionConfig.fromJson,
    ),
    master: (j['master'] as Map<String, dynamic>?) ?? const {},
    versions: (j['versions'] as Map<String, dynamic>? ?? const {}).map(
      (k, v) => MapEntry(k, v as String),
    ),
  );

  final String lang;
  final List<Language> languages;
  final Map<String, bool> flags;
  final List<SectionConfig> sections;
  final Map<String, dynamic> master;
  final Map<String, String> versions;

  bool flag(String name) => flags[name] ?? false;

  List<Deity> get deities => _list(
    (master['deities'] as Map<String, dynamic>?)?['items'],
    Deity.fromJson,
  );

  /// The deity with [key], if the server knows it.
  Deity? deity(String key) {
    for (final d in deities) {
      if (d.key == key) return d;
    }
    return null;
  }
}

class ContentSummary {
  const ContentSummary({
    required this.slug,
    required this.type,
    this.category = '',
    this.deity = '',
    required this.title,
    this.audioUrl = '',
    this.status = '',
  });

  factory ContentSummary.fromJson(Map<String, dynamic> j) => ContentSummary(
    slug: j['slug'] as String,
    type: j['type'] as String,
    category: j['category'] as String? ?? '',
    deity: j['deity'] as String? ?? '',
    title: j['title'] as String,
    audioUrl: j['audio_url'] as String? ?? '',
    status: j['status'] as String? ?? '',
  );

  final String slug, type, category, deity, title, audioUrl, status;
}

class ContentItem {
  const ContentItem({
    required this.slug,
    required this.type,
    this.category = '',
    this.deity = '',
    required this.lang,
    required this.originalLang,
    required this.title,
    required this.original,
    this.transliteration = '',
    this.meaning = '',
    this.audioUrl = '',
  });

  factory ContentItem.fromJson(Map<String, dynamic> j) => ContentItem(
    slug: j['slug'] as String,
    type: j['type'] as String,
    category: j['category'] as String? ?? '',
    deity: j['deity'] as String? ?? '',
    lang: j['lang'] as String,
    originalLang: j['original_lang'] as String,
    title: j['title'] as String,
    original: j['original'] as String? ?? '',
    transliteration: j['transliteration'] as String? ?? '',
    meaning: j['meaning'] as String? ?? '',
    audioUrl: j['audio_url'] as String? ?? '',
  );

  final String slug,
      type,
      category,
      deity,
      lang,
      originalLang,
      title,
      original,
      transliteration,
      meaning,
      audioUrl;
}

/// Editable text of a content item, as the admin panel sees it.
class ContentText {
  ContentText({
    required this.lang,
    required this.kind,
    required this.body,
    this.reviewStatus = 'draft',
  });

  factory ContentText.fromJson(Map<String, dynamic> j) => ContentText(
    lang: j['lang'] as String,
    kind: j['kind'] as String,
    body: j['body'] as String,
    reviewStatus: j['review_status'] as String,
  );

  String lang, kind, body, reviewStatus;

  static const kinds = ['title', 'original', 'transliteration', 'meaning'];
  static const reviewStates = ['draft', 'reviewed', 'published'];

  Map<String, dynamic> toJson() => {
    'lang': lang,
    'kind': kind,
    'body': body,
    'review_status': reviewStatus,
  };
}

class ContentRecord {
  ContentRecord({
    required this.slug,
    required this.type,
    this.category = '',
    this.deity = '',
    required this.originalLang,
    this.audioUrl = '',
    this.status = 'draft',
    this.sortOrder = 0,
    List<ContentText>? texts,
  }) : texts = texts ?? [];

  factory ContentRecord.fromJson(Map<String, dynamic> j) => ContentRecord(
    slug: j['slug'] as String,
    type: j['type'] as String,
    category: j['category'] as String? ?? '',
    deity: j['deity'] as String? ?? '',
    originalLang: j['original_lang'] as String,
    audioUrl: j['audio_url'] as String? ?? '',
    status: j['status'] as String,
    sortOrder: j['sort_order'] as int? ?? 0,
    texts: _list(j['texts'], ContentText.fromJson),
  );

  String slug, type, category, deity, originalLang, audioUrl, status;
  int sortOrder;
  List<ContentText> texts;

  static const statuses = ['draft', 'published', 'archived'];

  Map<String, dynamic> toJson() => {
    'slug': slug,
    'type': type,
    'category': category,
    'deity': deity,
    'original_lang': originalLang,
    'audio_url': audioUrl,
    'status': status,
    'sort_order': sortOrder,
    'texts': [for (final t in texts) t.toJson()],
  };
}

class User {
  const User({
    required this.id,
    this.email = '',
    this.name = '',
    this.roles = const [],
  });

  factory User.fromJson(Map<String, dynamic> j) => User(
    id: j['id'] as String,
    email: j['email'] as String? ?? '',
    name: j['name'] as String? ?? '',
    roles: (j['roles'] as List? ?? const []).cast<String>(),
  );

  final String id, email, name;
  final List<String> roles;

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'roles': roles,
  };

  bool hasRole(String role) => roles.contains('admin') || roles.contains(role);

  /// Whether this user may use the admin panel at all.
  bool get isStaff =>
      const ['admin', 'editor', 'translator'].any(roles.contains);
}

class AuthProviders {
  const AuthProviders({this.googleClientId = '', this.devLogin = false});

  factory AuthProviders.fromJson(Map<String, dynamic> j) => AuthProviders(
    googleClientId: j['google_client_id'] as String? ?? '',
    devLogin: j['dev_login'] as bool? ?? false,
  );

  final String googleClientId;
  final bool devLogin;
}

class Session {
  const Session(this.token, this.user);
  final String token;
  final User user;
}

class ConfigSummary {
  const ConfigSummary({
    required this.key,
    required this.variant,
    required this.latestVersion,
    this.publishedVersion,
  });

  factory ConfigSummary.fromJson(Map<String, dynamic> j) => ConfigSummary(
    key: j['key'] as String,
    variant: j['variant'] as String,
    latestVersion: j['latest_version'] as int,
    publishedVersion: j['published_version'] as int?,
  );

  final String key, variant;
  final int latestVersion;
  final int? publishedVersion;
}

class ConfigDocument {
  const ConfigDocument({
    required this.key,
    required this.variant,
    required this.version,
    required this.scope,
    required this.body,
    required this.status,
    required this.createdAt,
  });

  factory ConfigDocument.fromJson(Map<String, dynamic> j) => ConfigDocument(
    key: j['key'] as String,
    variant: j['variant'] as String,
    version: j['version'] as int,
    scope: (j['scope'] as Map<String, dynamic>?) ?? const {},
    body: j['body'] as Map<String, dynamic>,
    status: j['status'] as String,
    createdAt: DateTime.parse(j['created_at'] as String),
  );

  final String key, variant, status;
  final int version;
  final Map<String, dynamic> scope, body;
  final DateTime createdAt;
}

/// Strings for the side-by-side translation editor.
class StringTable {
  const StringTable({
    required this.langs,
    required this.keys,
    required this.values,
  });

  factory StringTable.fromJson(Map<String, dynamic> j) => StringTable(
    langs: (j['langs'] as List).cast<String>(),
    keys: (j['keys'] as List).cast<String>(),
    values: (j['values'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(
        k,
        (v as Map<String, dynamic>).map((l, s) => MapEntry(l, s as String)),
      ),
    ),
  );

  final List<String> langs, keys;
  final Map<String, Map<String, String>> values;

  String value(String key, String lang) => values[key]?[lang] ?? '';
}
