import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bappa_core/bappa_core.dart';
import 'package:bappa_mobile/src/app.dart';
import 'package:bappa_mobile/src/app_state.dart';
import 'package:bappa_mobile/src/darshan/deity_art.dart';
import 'package:bappa_mobile/src/panchang/moon_phase.dart';
import 'package:bappa_mobile/src/stories/sant_portrait.dart';
import 'package:bappa_mobile/src/stories/stories_row.dart';
import 'package:bappa_mobile/src/stories/story_viewer.dart';
import 'package:bappa_mobile/src/ui/art.dart';
import 'package:bappa_mobile/src/ui/share.dart';
import 'package:bappa_mobile/src/ui/dates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _strings = {
  'deity.ganesh': 'गणपती',
  'darshan.meaning.ganesh': 'सर्व विघ्ने दूर करणाऱ्या गणपतीला नमस्कार.',
  'stories.darshan': 'दर्शन',
  'stories.suvichar': 'सुविचार',
  'stories.katha': 'कथा',
  'stories.share': 'शेअर करा',
  'stories.panchang': 'पंचांग',
  'masa.9': 'मार्गशीर्ष',
  'paksha.shukla': 'शुद्ध',
  'tithi.8': 'अष्टमी',
  'nakshatra.25': 'पूर्वा भाद्रपदा',
  'stories.share_text': '{title} — BappaApp वर पाहा: {link}',
  'stories.motivation': 'प्रेरणा',
  'stories.meaning': 'अर्थ',
  'sant.tukaram': 'संत तुकाराम',
};

Map<String, Object?> _darshan(String date) => {
  'date': date,
  'weekday': 'tue',
  'deity': {
    'key': 'ganesh',
    'name_key': 'deity.ganesh',
    'mantra': 'ॐ गं गणपतये नमः',
    'meaning_key': 'darshan.meaning.ganesh',
    'symbol': 'श्री',
    'image_url': 'https://bappaapp.com/art/ganesha-standing.webp',
    'scene_url': 'https://bappaapp.com/art/scene-kailash.webp',
  },
};

const _stories = [
  {
    'kind': 'dinvishesh',
    'year': 1887,
    'title': {'mr': 'राष्ट्रीय गणित दिवस'},
    'text': {'mr': 'रामानुजन यांचा जन्मदिवस'},
  },
  {
    'kind': 'katha',
    'title': {'mr': 'एकलव्याची गुरुभक्ती'},
    'image': 'https://bappaapp.com/art/ekalavya-archer.webp',
    'scene': 'https://bappaapp.com/art/scene-danda-forest.webp',
    'text': {'mr': 'एकलव्याने मातीच्या मूर्तीला गुरू मानले.'},
  },
  {
    'kind': 'suvichar',
    'text': {'mr': 'आजचा सुविचार', 'en': 'Thought of the day'},
  },
  {
    'kind': 'motivation',
    'text': {'mr': 'उठा, चला'},
  },
  {
    'kind': 'abhang',
    'sant': 'tukaram',
    'text': {'mr': 'सुंदर तें ध्यान'},
    'meaning': {'mr': 'विठ्ठलाचे रूप सुंदर आहे.'},
  },
];

Map<String, Object?> _panchang(String date) {
  Map<String, Object?> part(String key, [int index = 0]) => {
    'index': index,
    'key': key,
  };
  return {
    'date': date,
    'weekday': 'thu',
    'place': 'mumbai',
    'sunrise': '07:05',
    'sunset': '18:04',
    'rahu_kaal': {'start': '13:57', 'end': '15:19'},
    'tithi': part('tithi.8', 7),
    'paksha': 'shukla',
    'nakshatra': part('nakshatra.25'),
    'yoga': part('yoga.16'),
    'karana': part('karana.vishti'),
    'masa': part('masa.9'),
    'adhik': false,
    'ritu': 'hemant',
    'shaka': 1948,
    'samvatsara': part('samvatsara.40'),
  };
}

MockClient _backend(String today) => MockClient((req) async {
  final body = switch (req.url.path) {
    '/v1/i18n/mr' => {'lang': 'mr', 'version': '1', 'strings': _strings},
    '/v1/bootstrap' => {
      'lang': 'mr',
      'languages': const [],
      'flags': const {},
      'home': {'sections': const []},
      'master': {
        'sants': {
          'sants': [
            {
              'key': 'tukaram',
              'name_key': 'sant.tukaram',
              'look': {'headwear': 'pagdi', 'beard': true},
            },
          ],
        },
      },
      'versions': const {},
    },
    '/v1/darshan' => _darshan(today),
    '/v1/stories' => {'date': today, 'stories': _stories},
    '/v1/panchang' => _panchang(today),
    _ => null,
  };
  if (body == null) {
    return http.Response('{"error":{"code":"x","message":"no"}}', 503);
  }
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
});

Future<AppState> _start(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'lang': 'mr'});
  final today = isoDate(DateTime.now());
  final state = AppState(
    api: BappaApi(
      ApiClient(baseUrl: 'http://test', httpClient: _backend(today)),
    ),
    prefs: await SharedPreferences.getInstance(),
  );
  await tester.pumpWidget(BappaApp(state: state));
  await state.init();
  await tester.pumpAndSettle();
  return state;
}

/// Lets the viewer's opening transition finish without waiting on the
/// story timer, which pumpAndSettle would run to the end.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('share turns the story into a 9:16 image for the share sheet', (
    tester,
  ) async {
    final shared = <(Uint8List, String, String)>[];
    StoryViewer.share = (context, png, {required name, required text}) async {
      shared.add((png, name, text));
    };
    addTearDown(() => StoryViewer.share = sharePng);
    await _start(tester);
    await tester.tap(find.byKey(const Key('story-suvichar')));
    await _settle(tester);

    await tester.tap(find.byKey(const Key('story-share')));
    // The capture needs both the test clock and real time to move.
    var card = false;
    for (var i = 0; i < 40 && shared.isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      final c = find.byType(StoryShareCard);
      if (!card && c.evaluate().isNotEmpty) {
        card = true;
        // No label or date on top; the share date at the foot, by the
        // logo and the link.
        final inCard = find.descendant(of: c, matching: find.text('सुविचार'));
        expect(inCard, findsNothing);
        expect(
          find.descendant(of: c, matching: find.text('www.bappaapp.com')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: c, matching: find.byKey(const Key('share-date'))),
          findsOneWidget,
        );
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    expect(card, isTrue);
    expect(shared, hasLength(1));
    final (png, name, text) = shared.single;
    final image = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(png);
      return (await codec.getNextFrame()).image;
    });
    expect((image!.width, image.height), (1080, 1920));
    expect(name, 'bappaapp_सुविचार');
    expect(text, contains('सुविचार'));
    await tester.pump();
    expect(find.byType(StoryShareCard), findsNothing, reason: 'cleared after');
    await tester.tap(find.byKey(const Key('story-close')));
    await tester.pumpAndSettle();
  });

  testWidgets('the panchang story shows the lunar date and moon', (
    tester,
  ) async {
    final state = await _start(tester);
    await tester.tap(find.byKey(const Key('story-panchang')));
    await _settle(tester);
    expect(find.byType(StoryViewer), findsOneWidget);
    expect(find.text('मार्गशीर्ष शुद्ध अष्टमी'), findsOneWidget);
    expect(find.text('पूर्वा भाद्रपदा'), findsOneWidget);
    expect(find.byType(MoonPhase), findsWidgets);
    expect(state.seenStories, contains('panchang'));
    await tester.tap(find.byKey(const Key('story-close')));
    await tester.pumpAndSettle();
  });

  testWidgets('a dinvishesh shows its year, title and story', (tester) async {
    await _start(tester);
    await tester.tap(find.byKey(const Key('story-dinvishesh')));
    await _settle(tester);
    expect(find.text('1887'), findsOneWidget);
    expect(find.text('राष्ट्रीय गणित दिवस'), findsOneWidget);
    expect(find.text('रामानुजन यांचा जन्मदिवस'), findsOneWidget);
    expect(find.byType(CalendarLeaf), findsWidgets);
    await tester.tap(find.byKey(const Key('story-close')));
    await tester.pumpAndSettle();
  });

  testWidgets('a katha shows its picture, scene, title and story', (
    tester,
  ) async {
    await _start(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('story-katha')),
      120,
      scrollable: find.descendant(
        of: find.byType(StoriesRow),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.byKey(const Key('story-katha')));
    await _settle(tester);
    expect(find.text('एकलव्याची गुरुभक्ती'), findsOneWidget);
    expect(
      find.text('एकलव्याने मातीच्या मूर्तीला गुरू मानले.'),
      findsOneWidget,
    );
    expect(find.byType(ArtFigure), findsOneWidget);
    expect(find.byType(SceneBackdrop), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('story-close')));
    await tester.pumpAndSettle();
  });

  test('a library picture has a face crop beside it', () {
    expect(
      faceOf('https://bappaapp.com/art/karna-bow.webp'),
      'https://bappaapp.com/art/karna-bow-face.webp',
    );
    expect(
      faceOf('https://bappaapp.com/art/karna-bow-face.webp'),
      'https://bappaapp.com/art/karna-bow-face.webp',
    );
    expect(faceOf('https://x.org/a.jpg'), 'https://x.org/a.jpg');
  });

  testWidgets('every darshan deity has a drawing that paints', (tester) async {
    const keys = [
      'ganesh',
      'shiv',
      'vitthal',
      'datta',
      'devi',
      'hanuman',
      'surya',
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Wrap(
          children: [for (final k in keys) DeityArt(deityKey: k, size: 120)],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    for (final k in keys) {
      expect(DeityArt.has(k), isTrue, reason: k);
    }
    expect(DeityArt.has('unknown'), isFalse);
  });

  testWidgets('the row shows darshan first, then the day\'s stories', (
    tester,
  ) async {
    await _start(tester);
    for (final id in [
      'darshan',
      'panchang',
      'dinvishesh',
      'katha',
      'suvichar',
      'motivation',
      'abhang',
    ]) {
      // The row scrolls sideways; later circles start off screen.
      await tester.scrollUntilVisible(
        find.byKey(Key('story-$id')),
        120,
        scrollable: find.descendant(
          of: find.byType(StoriesRow),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.byKey(Key('story-$id')), findsOneWidget, reason: id);
    }
    expect(find.text('संत तुकाराम'), findsOneWidget, reason: 'sant label');
    expect(find.byType(SantPortrait), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap opens a story; taps go on and back; it plays through', (
    tester,
  ) async {
    final state = await _start(tester);
    await tester.tap(find.byKey(const Key('story-suvichar')));
    await _settle(tester);
    expect(find.byType(StoryViewer), findsOneWidget);
    expect(find.text('आजचा सुविचार'), findsOneWidget);
    expect(state.seenStories, {'suvichar'});

    // Right side: next.
    await tester.tapAt(const Offset(380, 500));
    await _settle(tester);
    expect(find.text('उठा, चला'), findsOneWidget);

    // Left side: back.
    await tester.tapAt(const Offset(20, 500));
    await _settle(tester);
    expect(find.text('आजचा सुविचार'), findsOneWidget);

    // Left alone, it moves on by itself to the abhang, then closes.
    await tester.pump(const Duration(seconds: 7));
    await _settle(tester);
    await tester.pump(const Duration(seconds: 7));
    await _settle(tester);
    expect(find.text('सुंदर तें ध्यान'), findsOneWidget);
    expect(find.text('विठ्ठलाचे रूप सुंदर आहे.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 12));
    await tester.pumpAndSettle();
    expect(find.byType(StoryViewer), findsNothing);
    expect(state.seenStories, {'suvichar', 'motivation', 'abhang'});
    expect(tester.takeException(), isNull);
  });

  testWidgets('the darshan story shows the deity; close shuts it', (
    tester,
  ) async {
    await _start(tester);
    await tester.tap(find.byKey(const Key('story-darshan')));
    await _settle(tester);
    expect(find.text('ॐ गं गणपतये नमः'), findsOneWidget);
    // The picture and scene from the config; offline here, so the
    // drawing stands in for the picture.
    expect(find.byType(ArtFigure), findsOneWidget);
    expect(find.byType(SceneBackdrop), findsOneWidget);
    expect(find.byKey(const Key('story-open-darshan')), findsNothing);

    await tester.tap(find.byKey(const Key('story-close')));
    await tester.pumpAndSettle();
    expect(find.byType(StoryViewer), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
