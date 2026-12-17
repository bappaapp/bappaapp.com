import 'dart:convert';

import 'package:bappa_core/bappa_core.dart';
import 'package:bappa_mobile/src/app.dart';
import 'package:bappa_mobile/src/app_state.dart';
import 'package:bappa_mobile/src/library/library_screen.dart';
import 'package:bappa_mobile/src/screens/content_detail_screen.dart';
import 'package:bappa_mobile/src/ui/art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _strings = {
  'nav.library': 'संग्रह',
  'library.title': 'वाचन संग्रह',
  'library.aarti': 'आरत्या',
  'library.stotra': 'स्तोत्रे',
  'library.remedy': 'घरगुती उपाय',
  'library.remedy.note': 'डॉक्टरांचा सल्ला घ्या.',
  'library.count.other': '{count} वाचण्यासाठी',
  'library.soon': 'लवकरच',
  'library.all': 'सर्व',
  'deity.ganesh': 'गणपती',
  'deity.shiv': 'शिव',
  'remedy.cat.cold_cough': 'सर्दी-खोकला',
};

final _shelves = [
  {
    'key': 'aarti',
    'type': 'aarti',
    'name_key': 'library.aarti',
    'icon': 'flame',
    'gradient': 'sunrise',
    'layout': 'verse',
    'count': 2,
    'categories': [
      {'key': 'ganesh', 'name_key': 'deity.ganesh', 'count': 1},
      {'key': 'shiv', 'name_key': 'deity.shiv', 'count': 1},
      {'key': 'devi', 'name_key': 'deity.devi', 'count': 0},
    ],
  },
  {
    'key': 'stotra',
    'type': 'stotra',
    'name_key': 'library.stotra',
    'gradient': 'kumkum',
    'count': 0,
    'categories': <Object>[],
  },
  {
    'key': 'remedy',
    'type': 'remedy',
    'name_key': 'library.remedy',
    'icon': 'leaf',
    'gradient': 'teal',
    'layout': 'prose',
    'note_key': 'library.remedy.note',
    'count': 1,
    'categories': [
      {'key': 'cold_cough', 'name_key': 'remedy.cat.cold_cough', 'count': 1},
    ],
  },
];

final _items = [
  {
    'slug': 'sukhkarta',
    'type': 'aarti',
    'category': 'ganesh',
    'deity': 'ganesh',
    'title': 'सुखकर्ता',
  },
  {
    'slug': 'lavthavati',
    'type': 'aarti',
    'category': 'shiv',
    'deity': 'shiv',
    'title': 'लवथवती',
  },
  {
    'slug': 'haldi-doodh',
    'type': 'remedy',
    'category': 'cold_cough',
    'title': 'हळदीचे दूध',
  },
];

MockClient _backend(List<Uri> calls) => MockClient((req) async {
  calls.add(req.url);
  final q = req.url.queryParameters;
  final path = req.url.path;
  final Object? body = switch (path) {
    '/v1/i18n/mr' => {'lang': 'mr', 'version': '1', 'strings': _strings},
    '/v1/bootstrap' => {
      'lang': 'mr',
      'languages': const [],
      'flags': const {},
      'home': {'sections': const []},
      'master': {
        'deities': {
          'items': [
            {
              'key': 'shiv',
              'name_key': 'deity.shiv',
              'image_url':
                  'https://bappaapp.com/art/shiva-standing-trishul.webp',
              'scene_url': 'https://bappaapp.com/art/scene-kailash.webp',
            },
          ],
        },
      },
      'versions': const {},
    },
    '/v1/library' => {'shelves': _shelves},
    '/v1/content' => {
      'items': [
        for (final it in _items)
          if (it['type'] == q['type'] &&
              (q['category'] == null || it['category'] == q['category']))
            it,
      ],
    },
    _ when path.startsWith('/v1/content/') => {
      'slug': path.split('/').last,
      'type': 'x',
      'lang': 'mr',
      'original_lang': 'mr',
      'title': 'शीर्षक',
      'deity': path.endsWith('lavthavati') ? 'shiv' : '',
      'original': 'मजकूर ${path.split('/').last}',
    },
    _ => null,
  };
  if (body == null) {
    return http.Response('{"error":{"code":"x","message":"no"}}', 404);
  }
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
});

Future<List<Uri>> _openLibrary(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'lang': 'mr'});
  final calls = <Uri>[];
  final state = AppState(
    api: BappaApi(
      ApiClient(baseUrl: 'http://test', httpClient: _backend(calls)),
    ),
    prefs: await SharedPreferences.getInstance(),
  );
  await tester.pumpWidget(BappaApp(state: state));
  await state.init();
  await tester.pumpAndSettle();
  await tester.tap(find.text('संग्रह'));
  await tester.pumpAndSettle();
  expect(find.byType(LibraryScreen), findsOneWidget);
  return calls;
}

void main() {
  testWidgets('shelves show their counts; an empty one is coming soon', (
    tester,
  ) async {
    await _openLibrary(tester);
    expect(find.text('आरत्या'), findsOneWidget);
    expect(find.text('2 वाचण्यासाठी'), findsOneWidget);
    expect(find.text('लवकरच'), findsOneWidget);

    await tester.tap(find.byKey(const Key('shelf-stotra')));
    await tester.pumpAndSettle();
    expect(find.byType(LibraryScreen), findsOneWidget, reason: 'not opened');
  });

  testWidgets('shelf, then category, then item', (tester) async {
    final calls = await _openLibrary(tester);
    await tester.tap(find.byKey(const Key('shelf-aarti')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-all')), findsOneWidget);
    expect(find.byKey(const Key('category-shiv')), findsOneWidget);
    // Shiv has a picture, so his badge is his face rather than a letter.
    expect(find.byKey(const Key('deity-badge-shiv')), findsOneWidget);
    expect(find.byKey(const Key('deity-badge-devi')), findsNothing);
    expect(
      find.byKey(const Key('category-devi')),
      findsNothing,
      reason: 'empty categories are hidden',
    );

    await tester.tap(find.byKey(const Key('category-shiv')));
    await tester.pumpAndSettle();
    expect(calls.last.queryParameters, containsPair('category', 'shiv'));
    expect(find.byKey(const Key('item-lavthavati')), findsOneWidget);
    expect(find.byKey(const Key('deity-badge-shiv')), findsOneWidget);
    // Titled by the deity, the aarti's own name under it.
    final row = find.byKey(const Key('item-lavthavati'));
    expect(
      find.descendant(of: row, matching: find.text('शिव')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text('लवथवती')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('item-sukhkarta')), findsNothing);

    await tester.tap(find.byKey(const Key('item-lavthavati')));
    await tester.pumpAndSettle();
    expect(find.byType(ContentDetailScreen), findsOneWidget);
    expect(find.text('मजकूर lavthavati'), findsOneWidget);
    expect(find.byKey(const Key('content-note')), findsNothing);
    expect(
      find.byKey(const Key('content-deity')),
      findsOneWidget,
      reason: 'the deity stands in the header',
    );
    expect(find.byType(SceneBackdrop), findsOneWidget);
  });

  testWidgets('a flat shelf opens straight on every item', (tester) async {
    final aarti = _shelves[0];
    aarti['flat'] = true;
    addTearDown(() => aarti.remove('flat'));
    await _openLibrary(tester);
    await tester.tap(find.byKey(const Key('shelf-aarti')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-all')), findsNothing);
    expect(find.byKey(const Key('item-sukhkarta')), findsOneWidget);
    expect(find.byKey(const Key('item-lavthavati')), findsOneWidget);
    expect(find.text('गणपती'), findsOneWidget, reason: 'deity under title');
  });

  testWidgets('"All" lists every category', (tester) async {
    await _openLibrary(tester);
    await tester.tap(find.byKey(const Key('shelf-aarti')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-all')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('item-sukhkarta')), findsOneWidget);
    expect(find.byKey(const Key('item-lavthavati')), findsOneWidget);
    expect(find.text('शिव'), findsOneWidget, reason: 'deity as title');
  });

  testWidgets('one category opens straight on its items, prose with a note', (
    tester,
  ) async {
    await _openLibrary(tester);
    await tester.tap(find.byKey(const Key('shelf-remedy')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-all')), findsNothing);
    await tester.tap(find.byKey(const Key('item-haldi-doodh')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('content-note')), findsOneWidget);
    expect(find.text('डॉक्टरांचा सल्ला घ्या.'), findsOneWidget);
    expect(
      tester
          .widget<ContentDetailScreen>(find.byType(ContentDetailScreen))
          .prose,
      isTrue,
    );
  });
}
