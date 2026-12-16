/// A shelf in the reading library (aartis, stotras, mantras, home remedies,
/// ...), as `GET /v1/library` serves it from the "master.library" config.
class LibraryShelf {
  const LibraryShelf({
    required this.key,
    required this.type,
    required this.nameKey,
    this.descKey = '',
    this.icon = '',
    this.glyph = '',
    this.gradient = 'sunrise',
    this.layout = 'verse',
    this.noteKey = '',
    this.flat = false,
    this.count = 0,
    this.categories = const [],
  });

  factory LibraryShelf.fromJson(Map<String, dynamic> j) => LibraryShelf(
    key: j['key'] as String,
    type: j['type'] as String,
    nameKey: j['name_key'] as String,
    descKey: j['desc_key'] as String? ?? '',
    icon: j['icon'] as String? ?? '',
    glyph: j['glyph'] as String? ?? '',
    gradient: j['gradient'] as String? ?? 'sunrise',
    layout: (j['layout'] as String?)?.isNotEmpty == true
        ? j['layout'] as String
        : 'verse',
    noteKey: j['note_key'] as String? ?? '',
    flat: j['flat'] as bool? ?? false,
    count: j['count'] as int? ?? 0,
    categories: [
      for (final c in j['categories'] as List? ?? const [])
        LibraryCategory.fromJson(c as Map<String, dynamic>),
    ],
  );

  final String key, type, nameKey, descKey, icon, glyph, gradient, layout;
  final String noteKey;

  /// Opens straight on all items, each labelled with its category.
  final bool flat;

  /// Published items on the shelf.
  final int count;
  final List<LibraryCategory> categories;

  /// Prose (left-aligned paragraphs) rather than centred verse.
  bool get isProse => layout == 'prose';

  /// The categories that have something to read.
  List<LibraryCategory> get filled => [
    for (final c in categories)
      if (c.count > 0) c,
  ];
}

class LibraryCategory {
  const LibraryCategory({
    required this.key,
    required this.nameKey,
    this.count = 0,
  });

  factory LibraryCategory.fromJson(Map<String, dynamic> j) => LibraryCategory(
    key: j['key'] as String,
    nameKey: j['name_key'] as String,
    count: j['count'] as int? ?? 0,
  );

  final String key, nameKey;
  final int count;
}
