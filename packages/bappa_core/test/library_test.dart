import 'package:bappa_core/bappa_core.dart';
import 'package:test/test.dart';

void main() {
  test('shelf parses with defaults and lists only filled categories', () {
    final s = LibraryShelf.fromJson({
      'key': 'remedy',
      'type': 'remedy',
      'name_key': 'library.remedy',
      'layout': 'prose',
      'note_key': 'library.remedy.note',
      'count': 3,
      'categories': [
        {'key': 'cold_cough', 'name_key': 'remedy.cat.cold_cough', 'count': 3},
        {'key': 'sleep', 'name_key': 'remedy.cat.sleep', 'count': 0},
      ],
    });
    expect(s.isProse, isTrue);
    expect(s.gradient, 'sunrise', reason: 'default gradient');
    expect(s.filled.map((c) => c.key), ['cold_cough']);

    final verse = LibraryShelf.fromJson({
      'key': 'aarti',
      'type': 'aarti',
      'name_key': 'library.aarti',
      'layout': '',
    });
    expect(verse.isProse, isFalse, reason: 'empty layout is verse');
    expect(verse.categories, isEmpty);
  });

  test('content without a deity or category still parses', () {
    final c = ContentSummary.fromJson({
      'slug': 'haldi-doodh',
      'type': 'remedy',
      'category': 'cold_cough',
      'title': 'हळदीचे दूध',
    });
    expect(c.deity, '');
    expect(c.category, 'cold_cough');
  });
}
