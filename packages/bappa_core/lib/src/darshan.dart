/// The deity shown in the daily darshan (`master.darshan` on the server).
class DarshanDeity {
  const DarshanDeity({
    required this.key,
    required this.nameKey,
    required this.mantra,
    required this.meaningKey,
    this.symbol = 'ॐ',
    this.imageUrl,
    this.sceneUrl,
    this.aarti,
    this.colors = const {},
  });

  factory DarshanDeity.fromJson(Map<String, dynamic> j) => DarshanDeity(
    key: j['key'] as String,
    nameKey: j['name_key'] as String,
    mantra: j['mantra'] as String,
    meaningKey: j['meaning_key'] as String,
    symbol: (j['symbol'] as String?) ?? 'ॐ',
    imageUrl: _nonEmpty(j['image_url']),
    sceneUrl: _nonEmpty(j['scene_url']),
    aarti: _nonEmpty(j['aarti']),
    colors: Map<String, String>.from(j['colors'] as Map? ?? const {}),
  );

  final String key, nameKey, meaningKey;

  /// Kept as written, usually Sanskrit or Marathi; not translated.
  final String mantra;

  /// Drawn in the deity's halo when there is no photo.
  final String symbol;

  /// An https photo to show instead of the drawn halo.
  final String? imageUrl;

  /// An https backdrop to show behind the deity in the story.
  final String? sceneUrl;

  /// Slug of the aarti to open from the darshan.
  final String? aarti;
  final Map<String, String> colors;

  /// The colour [name] (primary, accent, background) as ARGB.
  int color(String name, {int fallback = 0xFFFF5722}) {
    final hex = colors[name];
    if (hex == null || hex.length != 7 || !hex.startsWith('#')) return fallback;
    final v = int.tryParse(hex.substring(1), radix: 16);
    return v == null ? fallback : 0xFF000000 | v;
  }

  Map<String, dynamic> toJson() => {
    'key': key,
    'name_key': nameKey,
    'mantra': mantra,
    'meaning_key': meaningKey,
    'symbol': symbol,
    'image_url': ?imageUrl,
    'scene_url': ?sceneUrl,
    'aarti': ?aarti,
    'colors': colors,
  };
}

/// Today's darshan: chosen by the day's festival, or else the weekday.
class Darshan {
  const Darshan({
    required this.date,
    required this.weekday,
    required this.deity,
    this.festival,
  });

  factory Darshan.fromJson(Map<String, dynamic> j) => Darshan(
    date: j['date'] as String,
    weekday: j['weekday'] as String,
    festival: _nonEmpty(j['festival']),
    deity: DarshanDeity.fromJson(j['deity'] as Map<String, dynamic>),
  );

  /// YYYY-MM-DD.
  final String date;

  /// mon..sun.
  final String weekday;

  /// Festival key when a festival chose the deity; its name is the string
  /// `festival.<key>`.
  final String? festival;
  final DarshanDeity deity;

  Map<String, dynamic> toJson() => {
    'date': date,
    'weekday': weekday,
    'festival': ?festival,
    'deity': deity.toJson(),
  };
}

String? _nonEmpty(Object? v) => v is String && v.isNotEmpty ? v : null;
