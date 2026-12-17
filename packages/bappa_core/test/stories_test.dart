import 'package:bappa_core/bappa_core.dart';
import 'package:test/test.dart';

void main() {
  test('a story shows the reader\'s language, falling back', () {
    final s = Story.fromJson({
      'kind': 'suvichar',
      'text': {'mr': 'सेवा हीच खरी पूजा.', 'en': 'Service is worship.'},
    });
    expect(s.textFor('en'), 'Service is worship.');
    expect(s.textFor('hi'), 'सेवा हीच खरी पूजा.', reason: 'hi falls to mr');
    expect(s.meaningFor('en'), isNull);
  });

  test('an abhang keeps its words, with a meaning per language', () {
    final s = Story.fromJson({
      'kind': 'abhang',
      'sant': 'tukaram',
      'text': {'mr': 'सुंदर तें ध्यान'},
      'meaning': {'en': 'How beautiful', 'hi': 'कितना सुंदर'},
    });
    expect(s.isAbhang, isTrue);
    expect(s.textFor('en'), 'सुंदर तें ध्यान');
    expect(s.meaningFor('hi'), 'कितना सुंदर');
  });

  test('a dinvishesh has a title and a year', () {
    final s = Story.fromJson({
      'kind': 'dinvishesh',
      'year': 1887,
      'title': {'mr': 'राष्ट्रीय गणित दिवस', 'en': 'National Mathematics Day'},
      'text': {'mr': 'रामानुजन'},
    });
    expect(s.isDinvishesh, isTrue);
    expect(s.year, 1887);
    expect(s.titleFor('en'), 'National Mathematics Day');
    expect(s.titleFor('hi'), 'राष्ट्रीय गणित दिवस');
    expect(Story.fromJson({'kind': 'suvichar'}).titleFor('mr'), '');
  });

  test('a katha has a picture and a scene', () {
    final s = Story.fromJson({
      'kind': 'katha',
      'title': {'mr': 'एकलव्य'},
      'image': 'https://bappaapp.com/art/ekalavya-archer.webp',
      'scene': '',
      'text': {'mr': 'कथा'},
    });
    expect(s.isKatha, isTrue);
    expect(s.image, 'https://bappaapp.com/art/ekalavya-archer.webp');
    expect(s.scene, isNull);
  });

  test('sants come from the bootstrap', () {
    final b = Bootstrap.fromJson({
      'lang': 'mr',
      'languages': const [],
      'flags': <String, dynamic>{},
      'home': {'sections': const []},
      'master': {
        'sants': {
          'sants': [
            {
              'key': 'tukaram',
              'name_key': 'sant.tukaram',
              'look': {
                'headwear': 'pagdi',
                'shawl_color': '#B85C1E',
                'beard': true,
              },
            },
          ],
        },
      },
      'versions': <String, dynamic>{},
    });
    final s = SantCatalog.fromBootstrap(b)!.byKey('tukaram')!;
    expect(s.look.headwear, 'pagdi');
    expect(s.look.beard, isTrue);
    expect(s.imageUrl, isNull);
  });
}
