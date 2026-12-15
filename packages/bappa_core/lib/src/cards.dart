import 'models.dart';

List<T> _list<T>(Object? v, T Function(Map<String, dynamic>) f) =>
    (v as List? ?? const []).map((e) => f(e as Map<String, dynamic>)).toList();

/// A card design: a layout the app draws, plus colours as `#RRGGBB`.
class CardDesign {
  const CardDesign({
    required this.key,
    required this.layout,
    required this.nameKey,
    required this.colors,
  });

  factory CardDesign.fromJson(Map<String, dynamic> j) => CardDesign(
    key: j['key'] as String,
    layout: j['layout'] as String,
    nameKey: j['name_key'] as String,
    colors: (j['colors'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, v as String),
    ),
  );

  final String key, layout, nameKey;
  final Map<String, String> colors;

  /// The colour [name] as ARGB, or [fallback] when missing or malformed.
  int color(String name, {int fallback = 0xFF000000}) {
    final hex = colors[name];
    if (hex == null || hex.length != 7 || !hex.startsWith('#')) return fallback;
    final v = int.tryParse(hex.substring(1), radix: 16);
    return v == null ? fallback : 0xFF000000 | v;
  }
}

/// Something to make a card for, such as Diwali greetings or a griha pravesh
/// invitation. [kind] is `greeting` or `invite`.
class CardOccasion {
  const CardOccasion({
    required this.key,
    required this.kind,
    required this.nameKey,
    required this.titleKey,
    required this.form,
    required this.motif,
    required this.designs,
    this.headerKey,
    this.messageKeys = const [],
  });

  factory CardOccasion.fromJson(Map<String, dynamic> j) => CardOccasion(
    key: j['key'] as String,
    kind: j['kind'] as String,
    nameKey: j['name_key'] as String,
    titleKey: j['title_key'] as String,
    headerKey: j['header_key'] as String?,
    form: j['form'] as String,
    motif: j['motif'] as String,
    messageKeys: (j['message_keys'] as List? ?? const []).cast<String>(),
    designs: (j['designs'] as List? ?? const []).cast<String>(),
  );

  final String key, kind, nameKey, titleKey, form, motif;
  final String? headerKey;
  final List<String> messageKeys;
  final List<String> designs;

  bool get isInvite => kind == 'invite';
}

/// Occasions and designs, from the `master.cards` config.
class CardCatalog {
  const CardCatalog({required this.occasions, required this.designs});

  factory CardCatalog.fromJson(Map<String, dynamic> j) => CardCatalog(
    occasions: _list(j['occasions'], CardOccasion.fromJson),
    designs: _list(j['designs'], CardDesign.fromJson),
  );

  static CardCatalog? fromBootstrap(Bootstrap b) {
    final raw = b.master['cards'];
    return raw is Map<String, dynamic> ? CardCatalog.fromJson(raw) : null;
  }

  final List<CardOccasion> occasions;
  final List<CardDesign> designs;

  List<CardOccasion> ofKind(String kind) =>
      occasions.where((o) => o.kind == kind).toList();

  /// The designs [o] allows, in the order it lists them.
  List<CardDesign> designsFor(CardOccasion o) => [
    for (final key in o.designs) ...designs.where((d) => d.key == key),
  ];
}
