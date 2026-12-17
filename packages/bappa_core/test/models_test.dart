import 'package:bappa_core/bappa_core.dart';
import 'package:test/test.dart';

void main() {
  test('bootstrap parses sections, flags and deities', () {
    final b = Bootstrap.fromJson({
      'lang': 'mr',
      'languages': [
        {
          'code': 'mr',
          'name': 'Marathi',
          'native_name': 'मराठी',
          'script': 'Deva',
        },
      ],
      'flags': {'mandal': true, 'ai_assistant': false},
      'home': {
        'sections': [
          {
            'id': 'welcome',
            'type': 'banner',
            'props': {'title_key': 'home.title'},
          },
          {
            'id': 'jap',
            'type': 'jap_card',
            'props': {'mantra': 'ॐ', 'target': 108},
          },
        ],
      },
      'master': {
        'deities': {
          'items': [
            {
              'key': 'ganesh',
              'name_key': 'deity.ganesh',
              'days': ['tue'],
              'image_url': 'https://bappaapp.com/art/ganesha-standing.webp',
              'scene_url': '',
            },
          ],
        },
      },
      'versions': {'home_layout': 'default@1'},
    });
    expect(b.languages.single.nativeName, 'मराठी');
    expect(b.flag('mandal'), isTrue);
    expect(b.flag('unknown'), isFalse);
    expect(b.sections.map((s) => s.type), ['banner', 'jap_card']);
    expect(b.sections[1].integer('target'), 108);
    expect(b.deities.single.key, 'ganesh');
    expect(
      b.deity('ganesh')?.imageUrl,
      'https://bappaapp.com/art/ganesha-standing.webp',
    );
    expect(b.deity('ganesh')?.sceneUrl, isNull);
    expect(b.deity('shiv'), isNull);
  });

  test('user roles', () {
    const editor = User(id: '1', email: 'a@b.c', roles: ['editor']);
    expect(editor.isStaff, isTrue);
    expect(editor.hasRole('editor'), isTrue);
    expect(editor.hasRole('finance'), isFalse);
    const admin = User(id: '2', email: 'a@b.c', roles: ['admin']);
    expect(admin.hasRole('finance'), isTrue);
    expect(const User(id: '3', email: 'a@b.c').isStaff, isFalse);
  });

  test('content record round trip', () {
    final r = ContentRecord(
      slug: 'a',
      type: 'aarti',
      deity: 'ganesh',
      originalLang: 'mr',
      texts: [
        ContentText(
          lang: 'mr',
          kind: 'original',
          body: 'सुखकर्ता',
          reviewStatus: 'published',
        ),
      ],
    );
    final back = ContentRecord.fromJson(r.toJson());
    expect(back.texts.single.body, 'सुखकर्ता');
    expect(back.status, 'draft');
  });
}
