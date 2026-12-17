import 'models.dart';

/// One of the day's stories: a dinvishesh, a katha, a suvichar, a
/// motivational thought or a sant's abhang, with its text in each language
/// it was written in.
class Story {
  const Story({
    required this.kind,
    this.sant = '',
    this.text = const {},
    this.meaning = const {},
    this.title = const {},
    this.year,
    this.image,
    this.scene,
  });

  factory Story.fromJson(Map<String, dynamic> j) => Story(
    kind: j['kind'] as String,
    sant: j['sant'] as String? ?? '',
    text: Map<String, String>.from(j['text'] as Map? ?? const {}),
    meaning: Map<String, String>.from(j['meaning'] as Map? ?? const {}),
    title: Map<String, String>.from(j['title'] as Map? ?? const {}),
    year: (j['year'] as num?)?.toInt(),
    image: _url(j['image']),
    scene: _url(j['scene']),
  );

  static String? _url(Object? v) => v is String && v.isNotEmpty ? v : null;

  final String kind;

  /// The saint the words are by (a key in master.sants), or empty.
  final String sant;
  final Map<String, String> text, meaning;

  /// What a dinvishesh or a katha is about, such as "राष्ट्रीय गणित दिवस".
  final Map<String, String> title;

  /// When a dinvishesh happened, if it was one year.
  final int? year;

  /// An https cut-out of who the story is about; a katha always has one.
  final String? image;

  /// An https backdrop for the story.
  final String? scene;

  bool get isAbhang => kind == 'abhang';
  bool get isDinvishesh => kind == 'dinvishesh';
  bool get isKatha => kind == 'katha';

  /// The title in [lang], through [fallbacks]; empty when there is none.
  String titleFor(String lang, [List<String> fallbacks = defaultFallbacks]) =>
      _pick(title, lang, fallbacks) ?? '';

  /// The text to show for [lang]. An abhang stays in the words it was
  /// written in; other stories fall back through [fallbacks].
  String textFor(String lang, [List<String> fallbacks = defaultFallbacks]) =>
      _pick(text, lang, fallbacks) ?? '';

  /// What the abhang means, in [lang] if there is a meaning for it.
  String? meaningFor(
    String lang, [
    List<String> fallbacks = defaultFallbacks,
  ]) => _pick(meaning, lang, fallbacks);

  static const defaultFallbacks = ['mr', 'hi', 'en'];

  static String? _pick(
    Map<String, String> m,
    String lang,
    List<String> fallbacks,
  ) {
    for (final l in [lang, ...fallbacks]) {
      final t = m[l];
      if (t != null && t.trim().isNotEmpty) return t;
    }
    return m.values.isEmpty ? null : m.values.first;
  }
}

/// How the app draws a sant until there is artwork.
class SantLook {
  const SantLook({
    this.headwear = 'none',
    this.headwearColor = '',
    this.shawlColor = '#B85C1E',
    this.skin = '',
    this.beard = false,
    this.tilak = '',
  });

  factory SantLook.fromJson(Map<String, dynamic> j) => SantLook(
    headwear: j['headwear'] as String? ?? 'none',
    headwearColor: j['headwear_color'] as String? ?? '',
    shawlColor: j['shawl_color'] as String? ?? '#B85C1E',
    skin: j['skin'] as String? ?? '',
    beard: j['beard'] as bool? ?? false,
    tilak: j['tilak'] as String? ?? '',
  );

  /// pagdi, topi, pallu or none.
  final String headwear;

  /// Colours as #RRGGBB; empty uses the drawing's default.
  final String headwearColor, shawlColor, skin;
  final bool beard;

  /// vaishnav, shaiva or none.
  final String tilak;
}

class Sant {
  const Sant({
    required this.key,
    required this.nameKey,
    this.imageUrl,
    this.look = const SantLook(),
  });

  factory Sant.fromJson(Map<String, dynamic> j) => Sant(
    key: j['key'] as String,
    nameKey: j['name_key'] as String,
    imageUrl: (j['image_url'] as String?)?.isNotEmpty == true
        ? j['image_url'] as String
        : null,
    look: SantLook.fromJson(j['look'] as Map<String, dynamic>? ?? const {}),
  );

  final String key, nameKey;
  final String? imageUrl;
  final SantLook look;
}

/// The "master.sants" document, sent in the bootstrap.
class SantCatalog {
  const SantCatalog(this.sants);

  factory SantCatalog.fromJson(Map<String, dynamic> j) => SantCatalog([
    for (final s in j['sants'] as List? ?? const [])
      Sant.fromJson(s as Map<String, dynamic>),
  ]);

  static SantCatalog? fromBootstrap(Bootstrap b) {
    final raw = b.master['sants'];
    return raw is Map<String, dynamic> ? SantCatalog.fromJson(raw) : null;
  }

  final List<Sant> sants;

  Sant? byKey(String key) {
    for (final s in sants) {
      if (s.key == key) return s;
    }
    return null;
  }
}
