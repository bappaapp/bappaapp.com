/// One limb of the panchang: the string key for its name and, when it ends
/// during the day, the moment it ends.
class PanchangPart {
  const PanchangPart({required this.key, this.index = 0, this.endsAt});

  factory PanchangPart.fromJson(Map<String, dynamic> j) => PanchangPart(
    key: j['key'] as String,
    index: (j['index'] as num?)?.toInt() ?? 0,
    endsAt: _time(j['ends_at']),
  );

  final String key;
  final int index;
  final DateTime? endsAt;

  Map<String, dynamic> toJson() => {
    'key': key,
    'index': index,
    if (endsAt != null) 'ends_at': endsAt!.toIso8601String(),
  };
}

/// The day's panchang as it stands at sunrise, from `GET /v1/panchang`.
/// Times of day are "HH:MM" in India Standard Time.
class Panchang {
  const Panchang({
    required this.date,
    required this.weekday,
    required this.place,
    required this.sunrise,
    required this.sunset,
    required this.rahuStart,
    required this.rahuEnd,
    required this.tithi,
    required this.paksha,
    required this.nakshatra,
    required this.yoga,
    required this.karana,
    required this.masa,
    required this.adhik,
    required this.ritu,
    required this.shaka,
    required this.samvatsara,
  });

  factory Panchang.fromJson(Map<String, dynamic> j) {
    final rahu = j['rahu_kaal'] as Map<String, dynamic>? ?? const {};
    PanchangPart part(String k) =>
        PanchangPart.fromJson(j[k] as Map<String, dynamic>);
    return Panchang(
      date: j['date'] as String,
      weekday: j['weekday'] as String,
      place: j['place'] as String? ?? '',
      sunrise: j['sunrise'] as String,
      sunset: j['sunset'] as String,
      rahuStart: rahu['start'] as String? ?? '',
      rahuEnd: rahu['end'] as String? ?? '',
      tithi: part('tithi'),
      paksha: j['paksha'] as String,
      nakshatra: part('nakshatra'),
      yoga: part('yoga'),
      karana: part('karana'),
      masa: part('masa'),
      adhik: j['adhik'] as bool? ?? false,
      ritu: j['ritu'] as String,
      shaka: (j['shaka'] as num).toInt(),
      samvatsara: part('samvatsara'),
    );
  }

  /// YYYY-MM-DD.
  final String date;

  /// sun..sat.
  final String weekday;

  /// Where sunrise is reckoned, such as "mumbai".
  final String place;
  final String sunrise, sunset, rahuStart, rahuEnd;
  final PanchangPart tithi, nakshatra, yoga, karana, masa, samvatsara;

  /// "shukla" or "krishna".
  final String paksha;

  /// An adhik (extra) month.
  final bool adhik;
  final String ritu;
  final int shaka;

  bool get isPurnimaOrAmavasya =>
      tithi.key == 'tithi.purnima' || tithi.key == 'tithi.amavasya';

  Map<String, dynamic> toJson() => {
    'date': date,
    'weekday': weekday,
    'place': place,
    'sunrise': sunrise,
    'sunset': sunset,
    'rahu_kaal': {'start': rahuStart, 'end': rahuEnd},
    'tithi': tithi.toJson(),
    'paksha': paksha,
    'nakshatra': nakshatra.toJson(),
    'yoga': yoga.toJson(),
    'karana': karana.toJson(),
    'masa': masa.toJson(),
    'adhik': adhik,
    'ritu': ritu,
    'shaka': shaka,
    'samvatsara': samvatsara.toJson(),
  };
}

DateTime? _time(Object? v) =>
    v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;
