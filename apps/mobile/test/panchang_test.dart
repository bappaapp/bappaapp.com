import 'dart:convert';

import 'package:bappa_core/bappa_core.dart';
import 'package:bappa_mobile/src/app.dart';
import 'package:bappa_mobile/src/app_state.dart';
import 'package:bappa_mobile/src/ui/dates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _strings = {
  'panchang.title': 'आजचे पंचांग',
  'panchang.tithi': 'तिथी',
  'panchang.until': '{time} पर्यंत',
  'panchang.until_tomorrow': 'उद्या {time} पर्यंत',
  'panchang.adhik': 'अधिक {masa}',
  'masa.3': 'ज्येष्ठ',
  'masa.9': 'मार्गशीर्ष',
  'paksha.shukla': 'शुद्ध',
  'tithi.8': 'अष्टमी',
  'tithi.purnima': 'पौर्णिमा',
  'nakshatra.25': 'पूर्वा भाद्रपदा',
  'time.late_night': 'रात्री {time}',
  'time.dawn': 'पहाटे {time}',
  'time.morning': 'सकाळी {time}',
  'time.afternoon': 'दुपारी {time}',
  'time.evening': 'सायं. {time}',
  'time.night': 'रात्री {time}',
};

Map<String, Object?> _panchang(
  String date, {
  String tithi = 'tithi.8',
  String masa = 'masa.9',
  bool adhik = false,
  String? tithiEnds,
}) {
  Map<String, Object?> part(String key, [String? ends]) => {
    'index': 0,
    'key': key,
    'ends_at': ?ends,
  };
  return {
    'date': date,
    'weekday': 'thu',
    'place': 'mumbai',
    'sunrise': '07:05',
    'sunset': '18:04',
    'rahu_kaal': {'start': '13:57', 'end': '15:19'},
    'tithi': part(tithi, tithiEnds),
    'paksha': 'shukla',
    'nakshatra': part('nakshatra.25'),
    'yoga': part('yoga.16'),
    'karana': part('karana.vishti'),
    'masa': part(masa),
    'adhik': adhik,
    'ritu': 'hemant',
    'shaka': 1948,
    'samvatsara': part('samvatsara.40'),
  };
}

Future<(AppState, List<Uri>)> _start(
  WidgetTester tester,
  Map<String, Object?>? Function() panchang, {
  Map<String, Object> prefs = const {},
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  final calls = <Uri>[];
  final client = MockClient((req) async {
    if (req.url.path == '/v1/panchang') calls.add(req.url);
    final body = switch (req.url.path) {
      '/v1/i18n/mr' => {'lang': 'mr', 'version': '1', 'strings': _strings},
      '/v1/bootstrap' => {
        'lang': 'mr',
        'languages': const [],
        'flags': const {},
        'home': {
          'sections': [
            {'id': 'panchang', 'type': 'panchang'},
          ],
        },
        'master': const {},
        'versions': const {},
      },
      '/v1/panchang' => panchang(),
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
  SharedPreferences.setMockInitialValues({'lang': 'mr', ...prefs});
  final state = AppState(
    api: BappaApi(ApiClient(baseUrl: 'http://test', httpClient: client)),
    prefs: await SharedPreferences.getInstance(),
  );
  await tester.pumpWidget(BappaApp(state: state));
  await state.init();
  await tester.pumpAndSettle();
  return (state, calls);
}

void main() {
  final today = isoDate(DateTime.now());

  test('12-hour times name the part of the day', () {
    final mr = Strings('mr', _strings);
    expect(clock12(mr, 0, 15), 'रात्री 12:15');
    expect(clock12(mr, 5, 40), 'पहाटे 5:40');
    expect(clock12(mr, 12, 0), 'दुपारी 12:00');
    expect(clock12(mr, 23, 27), 'रात्री 11:27');
    expect(clock12Of(mr, '13:57', to: '15:19'), 'दुपारी 1:57–3:19');
    expect(clock12Of(mr, '15:30', to: '16:52'), 'दुपारी 3:30 – सायं. 4:52');
    final en = Strings('en', const {});
    expect(clock12(en, 7, 5), '7:05 AM');
    expect(clock12(en, 0, 5), '12:05 AM');
    expect(clock12Of(en, '13:57', to: '15:19'), '1:57–3:19 PM');
    expect(clock12Of(en, '10:30', to: '12:00'), '10:30 AM – 12:00 PM');
  });

  testWidgets('home shows today\'s panchang and caches it', (tester) async {
    final end = DateTime.now().add(const Duration(days: 1));
    final (state, calls) = await _start(
      tester,
      () => _panchang(today, tithiEnds: end.toUtc().toIso8601String()),
    );
    expect(calls.single.queryParameters, {'date': today, 'region': 'MH'});
    expect(find.text('मार्गशीर्ष शुद्ध अष्टमी'), findsOneWidget);
    expect(find.text('पूर्वा भाद्रपदा'), findsOneWidget);
    final hm = clock12(state.strings, end.hour, end.minute);
    expect(find.text('उद्या $hm पर्यंत'), findsOneWidget);
    expect(find.text('सकाळी 7:05'), findsOneWidget);
    expect(find.text('सायं. 6:04'), findsOneWidget);
    expect(find.text('दुपारी 1:57–3:19'), findsOneWidget);
    expect(
      jsonDecode(state.prefs.getString('panchang')!)['date'],
      today,
      reason: 'cached for offline use',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('purnima stands alone; an adhik month says so', (tester) async {
    await _start(
      tester,
      () =>
          _panchang(today, tithi: 'tithi.purnima', masa: 'masa.3', adhik: true),
    );
    expect(find.text('अधिक ज्येष्ठ पौर्णिमा'), findsOneWidget);
  });

  testWidgets('offline: today\'s cache shows, a stale one does not', (
    tester,
  ) async {
    await _start(
      tester,
      () => null,
      prefs: {'panchang': jsonEncode(_panchang(today))},
    );
    expect(find.byKey(const Key('panchang-card')), findsOneWidget);
  });

  testWidgets('a stale cache waits on the server', (tester) async {
    final (_, calls) = await _start(
      tester,
      () => null,
      prefs: {'panchang': jsonEncode(_panchang('2020-01-07'))},
    );
    expect(find.byKey(const Key('panchang-card')), findsNothing);
    expect(find.byKey(const ValueKey('panchang-loading')), findsOneWidget);
    final before = calls.length;
    await tester.pump(const Duration(seconds: 1));
    expect(calls.length, before, reason: 'offline retries are throttled');
  });
}
