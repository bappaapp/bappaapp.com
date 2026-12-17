import 'package:bappa_core/bappa_core.dart';

/// YYYY-MM-DD for [d], as the API takes dates.
String isoDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// "रविवार, 24 जानेवारी 2027": weekday and month written out in the user's
/// language, or 24-01-2027 when those strings are missing.
String longDate(Strings s, DateTime d, {bool year = true}) {
  if (!s.has('month.1') || !s.has('weekday.1')) {
    return FormFieldDef.formatDate(d);
  }
  return '${s.t('weekday.${d.weekday}')}, ${d.day} ${s.t('month.${d.month}')}'
      '${year ? ' ${d.year}' : ''}';
}

/// The part of the day an hour falls in, as panchangs name it: रात्री,
/// पहाटे, सकाळी, दुपारी, सायं., रात्री.
String _dayPart(int h) => switch (h) {
  < 4 => 'late_night',
  < 6 => 'dawn',
  < 12 => 'morning',
  < 16 => 'afternoon',
  < 20 => 'evening',
  _ => 'night',
};

/// A 12-hour time such as "सकाळी 7:05" or "7:05 AM". [to] makes it a
/// range, "दुपारी 1:57–3:19", naming the part of the day once when both
/// ends share it.
String clock12(Strings s, int hour, int minute, {(int, int)? to}) {
  String bare(int h, int m) =>
      '${h % 12 == 0 ? 12 : h % 12}:${m.toString().padLeft(2, '0')}';
  String withPart(int h, String time) {
    final key = 'time.${_dayPart(h)}';
    if (!s.has(key)) return '$time ${h < 12 ? 'AM' : 'PM'}';
    return s.t(key, vars: {'time': time});
  }

  if (to == null) return withPart(hour, bare(hour, minute));
  final (h2, m2) = to;
  if (_dayPart(hour) == _dayPart(h2) && (hour < 12) == (h2 < 12)) {
    return withPart(hour, '${bare(hour, minute)}–${bare(h2, m2)}');
  }
  return '${withPart(hour, bare(hour, minute))} – '
      '${withPart(h2, bare(h2, m2))}';
}

/// [clock12] for an "HH:MM" string, as the server sends times of day.
String clock12Of(Strings s, String hhmm, {String? to}) {
  (int, int)? parse(String v) {
    final p = v.split(':');
    if (p.length != 2) return null;
    final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
    return h == null || m == null ? null : (h, m);
  }

  final a = parse(hhmm);
  if (a == null) return hhmm;
  final b = to == null ? null : parse(to);
  return clock12(s, a.$1, a.$2, to: b);
}
