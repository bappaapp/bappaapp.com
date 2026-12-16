import 'dart:convert';

import 'package:bappa_core/bappa_core.dart';
import 'package:bappa_mobile/src/app.dart';
import 'package:bappa_mobile/src/app_state.dart';
import 'package:bappa_mobile/src/darshan/darshan_art.dart';
import 'package:bappa_mobile/src/darshan/darshan_screen.dart';
import 'package:bappa_mobile/src/ui/dates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _strings = {
  'home.title': 'आजचे दर्शन',
  'deity.ganesh': 'गणपती',
  'darshan.mantra': 'मंत्र',
  'darshan.meaning': 'अर्थ',
  'darshan.meaning.ganesh': 'सर्व विघ्ने दूर करणाऱ्या गणपतीला नमस्कार.',
  'darshan.share': 'स्टेटसवर शेअर करा',
  'darshan.read_aarti': 'आरती वाचा',
  'festival.angaraki_chaturthi': 'अंगारकी चतुर्थी',
  'card.share': 'शेअर करा',
  'biodata.watermark': 'बाप्पा ॲपवर बनवले',
};

Map<String, Object?> _darshanJson(String date, {String? festival}) => {
  'date': date,
  'weekday': 'tue',
  'festival': ?festival,
  'deity': {
    'key': 'ganesh',
    'name_key': 'deity.ganesh',
    'mantra': 'ॐ गं गणपतये नमः',
    'meaning_key': 'darshan.meaning.ganesh',
    'symbol': 'श्री',
    'aarti': 'sukhkarta-dukhharta',
    'colors': {
      'primary': '#B3261E',
      'accent': '#FFC94A',
      'background': '#3B0A06',
    },
  },
};

/// A backend whose /v1/darshan answers [darshan], or 503 when it is null.
MockClient _backend(
  Map<String, Object?>? Function() darshan,
  List<Uri> calls,
) => MockClient((req) async {
  if (req.url.path == '/v1/darshan') calls.add(req.url);
  final body = switch (req.url.path) {
    '/v1/i18n/mr' => {'lang': 'mr', 'version': '1', 'strings': _strings},
    '/v1/bootstrap' => {
      'lang': 'mr',
      'languages': const [],
      'flags': const {},
      'home': {
        'sections': [
          {'id': 'darshan', 'type': 'darshan'},
        ],
      },
      'master': const {},
      'versions': const {},
    },
    '/v1/darshan' => darshan(),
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

Future<AppState> _start(
  WidgetTester tester, {
  Map<String, Object?>? Function()? darshan,
  Map<String, Object> prefs = const {},
  List<Uri>? calls,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'lang': 'mr', ...prefs});
  final state = AppState(
    api: BappaApi(
      ApiClient(
        baseUrl: 'http://test',
        httpClient: _backend(darshan ?? () => null, calls ?? []),
      ),
    ),
    prefs: await SharedPreferences.getInstance(),
  );
  await tester.pumpWidget(BappaApp(state: state));
  await state.init();
  await tester.pumpAndSettle();
  return state;
}

void main() {
  final today = isoDate(DateTime.now());

  testWidgets('home shows today\'s deity and opens the darshan page', (
    tester,
  ) async {
    final calls = <Uri>[];
    final state = await _start(
      tester,
      darshan: () => _darshanJson(today, festival: 'angaraki_chaturthi'),
      calls: calls,
    );
    expect(calls, isNotEmpty);
    expect(calls.first.queryParameters['date'], today);
    expect(find.text('गणपती'), findsOneWidget);
    expect(find.text('ॐ गं गणपतये नमः'), findsOneWidget);
    expect(
      find.text('अंगारकी चतुर्थी'),
      findsOneWidget,
      reason: 'festival chip',
    );
    expect(
      jsonDecode(state.prefs.getString('darshan')!)['date'],
      today,
      reason: 'cached for offline use',
    );

    await tester.tap(find.text('गणपती'));
    await tester.pumpAndSettle();
    expect(find.byType(DarshanScreen), findsOneWidget);
    expect(find.byKey(const Key('darshan-mantra')), findsOneWidget);
    expect(
      find.text('सर्व विघ्ने दूर करणाऱ्या गणपतीला नमस्कार.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('darshan-aarti')), findsOneWidget);

    await tester.tap(find.byKey(const Key('darshan-share')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('darshan-share-now')), findsOneWidget);
    expect(find.byType(DarshanStatusCard), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(DarshanStatusCard),
        matching: find.text('बाप्पा ॲपवर बनवले'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline, today\'s cached darshan is still shown', (
    tester,
  ) async {
    await _start(tester, prefs: {'darshan': jsonEncode(_darshanJson(today))});
    expect(find.text('गणपती'), findsOneWidget);
    expect(find.byKey(const ValueKey('darshan-loading')), findsNothing);
  });

  testWidgets('a stale cache is ignored and the title placeholder shows', (
    tester,
  ) async {
    final calls = <Uri>[];
    await _start(
      tester,
      prefs: {'darshan': jsonEncode(_darshanJson('2020-01-07'))},
      calls: calls,
    );
    expect(find.text('गणपती'), findsNothing);
    expect(find.byKey(const ValueKey('darshan-loading')), findsOneWidget);
    expect(find.text('आजचे दर्शन'), findsOneWidget);

    final before = calls.length;
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(calls.length, before, reason: 'offline retries are throttled');
  });

  testWidgets('a deity without an aarti hides the aarti button', (
    tester,
  ) async {
    final json = _darshanJson(today);
    (json['deity']! as Map<String, Object?>).remove('aarti');
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      AppScope(
        state: AppState(
          api: BappaApi(ApiClient(baseUrl: 'http://test')),
          prefs: await SharedPreferences.getInstance(),
        ),
        child: MaterialApp(
          home: DarshanScreen(darshan: Darshan.fromJson(json)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('darshan-share')), findsOneWidget);
    expect(find.byKey(const Key('darshan-aarti')), findsNothing);
  });
}
