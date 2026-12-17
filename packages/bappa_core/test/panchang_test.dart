import 'dart:convert';

import 'package:bappa_core/bappa_core.dart';
import 'package:test/test.dart';

const _json = '''
{"date":"2026-12-17","weekday":"thu","place":"mumbai","sunrise":"07:05",
"sunset":"18:04","rahu_kaal":{"start":"13:57","end":"15:19"},
"tithi":{"index":7,"key":"tithi.8","ends_at":"2026-12-17T23:27:00+05:30"},
"paksha":"shukla",
"nakshatra":{"index":24,"key":"nakshatra.25","ends_at":"2026-12-17T15:31:00+05:30"},
"yoga":{"index":15,"key":"yoga.16","ends_at":"2026-12-17T13:21:00+05:30"},
"karana":{"index":6,"key":"karana.vishti","ends_at":"2026-12-17T11:13:00+05:30"},
"masa":{"index":8,"key":"masa.9"},"adhik":false,"ritu":"hemant","shaka":1948,
"samvatsara":{"index":39,"key":"samvatsara.40"}}
''';

void main() {
  test('reads the server\'s panchang and writes it back the same', () {
    final p = Panchang.fromJson(jsonDecode(_json) as Map<String, dynamic>);
    expect(p.tithi.key, 'tithi.8');
    expect(p.tithi.endsAt, DateTime.utc(2026, 12, 17, 17, 57));
    expect(p.masa.endsAt, isNull);
    expect(p.rahuStart, '13:57');
    expect(p.shaka, 1948);
    final again = Panchang.fromJson(
      jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>,
    );
    expect(again.tithi.endsAt, p.tithi.endsAt);
    expect(again.samvatsara.key, 'samvatsara.40');
  });
}
