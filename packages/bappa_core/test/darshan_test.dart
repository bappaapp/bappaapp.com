import 'package:bappa_core/bappa_core.dart';
import 'package:test/test.dart';

void main() {
  test('darshan parses, keeps the mantra as written and round-trips', () {
    final d = Darshan.fromJson({
      'date': '2026-12-14',
      'weekday': 'mon',
      'festival': '',
      'deity': {
        'key': 'shiv',
        'name_key': 'deity.shiv',
        'mantra': 'ॐ नमः शिवाय',
        'meaning_key': 'darshan.meaning.shiv',
        'colors': {'primary': '#7986CB', 'background': 'navy'},
      },
    });
    expect(d.festival, isNull, reason: 'empty means no festival');
    expect(d.deity.mantra, 'ॐ नमः शिवाय');
    expect(d.deity.symbol, 'ॐ', reason: 'default symbol');
    expect(d.deity.aarti, isNull);
    expect(d.deity.color('primary'), 0xFF7986CB);
    expect(d.deity.color('background', fallback: 1), 1, reason: 'bad hex');
    expect(Darshan.fromJson(d.toJson()).deity.key, 'shiv');
  });
}
