import 'dart:convert';

import 'package:bappa_core/bappa_core.dart';
import 'package:bappa_mobile/src/app.dart';
import 'package:bappa_mobile/src/app_state.dart';
import 'package:bappa_mobile/src/screens/language_screen.dart';
import 'package:bappa_mobile/src/screens/profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A fake backend with the shapes the Go API returns.
MockClient fakeBackend({bool mandalFromServer = false}) =>
    MockClient((req) async {
      Object body;
      switch (req.url.path) {
        case '/v1/languages':
          body = {
            'languages': [
              {
                'code': 'mr',
                'name': 'Marathi',
                'native_name': 'मराठी',
                'script': 'Deva',
              },
              {
                'code': 'en',
                'name': 'English',
                'native_name': 'English',
                'script': 'Latn',
              },
            ],
          };
        case '/v1/i18n/mr':
          body = {
            'lang': 'mr',
            'version': '1',
            'strings': {
              'app.name': 'बाप्पा ॲप',
              'home.title': 'आजचे दर्शन',
              'home.aarti_of_day': 'आजची आरती',
              'nav.home': 'मुख्यपृष्ठ',
              'nav.library': 'संग्रह',
              'nav.jap': 'नामजप',
              'nav.sadhana': 'साधना',
              'sadhana.title': 'साधना',
              'nav.mandal': 'मंडळे',
              'jap.today': 'आज {count} जप',
              'profile.title': 'प्रोफाइल',
              'profile.guest': 'लॉग इन केलेले नाही',
              'auth.title': 'लॉग इन',
            },
          };
        case '/v1/bootstrap':
          body = {
            'lang': 'mr',
            'languages': [
              {
                'code': 'mr',
                'name': 'Marathi',
                'native_name': 'मराठी',
                'script': 'Deva',
              },
              {
                'code': 'en',
                'name': 'English',
                'native_name': 'English',
                'script': 'Latn',
              },
            ],
            'flags': {'mandal': mandalFromServer},
            'home': {
              'sections': [
                {
                  'id': 'welcome',
                  'type': 'banner',
                  'props': {'title_key': 'home.title'},
                },
                {'id': 'new', 'type': 'type_from_the_future', 'props': {}},
                {
                  'id': 'aotd',
                  'type': 'aarti_of_day',
                  'props': {'content_slug': 'sukhkarta-dukhharta'},
                },
                {
                  'id': 'jap',
                  'type': 'jap_card',
                  'props': {'mantra': 'ॐ गं गणपतये नमः'},
                },
                if (mandalFromServer)
                  {
                    'id': 'mandals',
                    'type': 'mandal_feed',
                    'props': {'limit': 5},
                  },
              ],
            },
            'master': const {},
            'versions': const {},
          };
        case '/v1/auth/providers':
          body = {'google_client_id': '', 'dev_login': true};
        case '/v1/auth/dev':
          final email = (jsonDecode(req.body) as Map)['email'];
          body = {
            'token': 't',
            'user': {'id': 'u1', 'email': email, 'name': '', 'roles': []},
          };
        case '/v1/content/sukhkarta-dukhharta':
          body = {
            'slug': 'sukhkarta-dukhharta',
            'type': 'aarti',
            'deity': 'ganesh',
            'lang': 'mr',
            'original_lang': 'mr',
            'title': 'सुखकर्ता दुःखहर्ता',
            'original': 'सुखकर्ता दुःखहर्ता वार्ता विघ्नाची।',
          };
        default:
          return http.Response(
            '{"error":{"code":"not_found","message":"no"}}',
            404,
          );
      }
      return http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

Future<AppState> startApp(
  WidgetTester tester, {
  bool mandalFromServer = false,
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final state = AppState(
    api: BappaApi(
      ApiClient(
        baseUrl: 'http://test',
        httpClient: fakeBackend(mandalFromServer: mandalFromServer),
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
  testWidgets(
    'first launch: pick a language, then the server-driven home shows',
    (tester) async {
      final state = await startApp(tester);

      expect(find.text('मराठी'), findsOneWidget);
      await tester.tap(find.text('मराठी'));
      await tester.pumpAndSettle();

      expect(state.lang, 'mr');
      expect(
        find.text('आजचे दर्शन'),
        findsOneWidget,
        reason: 'banner title from the Marathi bundle',
      );
      expect(
        find.text('सुखकर्ता दुःखहर्ता'),
        findsOneWidget,
        reason: 'aarti of the day loaded',
      );
      expect(
        find.text('आज 0 जप'),
        findsOneWidget,
        reason: 'jap card with {count}',
      );
      expect(
        find.text('मुख्यपृष्ठ'),
        findsOneWidget,
        reason: 'nav label from strings',
      );
      expect(find.text('मंडळे'), findsNothing, reason: 'no mandal tab');
    },
  );

  testWidgets('no mandal UI, even if the server still sends it', (
    tester,
  ) async {
    await startApp(tester, mandalFromServer: true, prefs: {'lang': 'mr'});
    expect(find.text('मंडळे'), findsNothing);
    expect(find.text('मुख्यपृष्ठ'), findsOneWidget, reason: 'home still shows');
  });

  testWidgets('the sadhana tab opens namjap, which counts taps', (
    tester,
  ) async {
    final state = await startApp(tester, prefs: {'lang': 'mr'});
    state.tab.value = 2;
    await tester.pumpAndSettle();
    expect(find.text('साधना'), findsWidgets, reason: 'tab and title');
    await tester.tap(find.byKey(const Key('sadhana-jap')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('jap-tap-area')));
    }
    await tester.pumpAndSettle();
    expect(state.jap.today, 3);
    expect(find.text('आज 3 जप'), findsOneWidget);

    // Back on the tab, the tile shows the new count.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sadhana-jap')), findsOneWidget);
    expect(find.text('आज 3 जप'), findsOneWidget);
  });

  testWidgets('the home jap card opens namjap on its own page', (tester) async {
    await startApp(tester, prefs: {'lang': 'mr'});
    await tester.ensureVisible(find.text('आज 0 जप'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('आज 0 जप'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('jap-tap-area')), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets('the profile button opens the profile, with a login', (
    tester,
  ) async {
    await startApp(tester, prefs: {'lang': 'mr'});
    expect(
      find.text('BappaApp'),
      findsOneWidget,
      reason: 'the name, untranslated',
    );
    await tester.tap(find.byKey(const Key('profile-button')));
    await tester.pumpAndSettle();
    expect(find.text('प्रोफाइल'), findsOneWidget);
    expect(find.text('लॉग इन केलेले नाही'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'लॉग इन'), findsOneWidget);
  });

  testWidgets('log in from the profile with the dev email login', (
    tester,
  ) async {
    final state = await startApp(tester, prefs: {'lang': 'mr'});
    await tester.tap(find.byKey(const Key('profile-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'लॉग इन'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('dev-email')),
      'bhakt@example.com',
    );
    await tester.tap(find.text('Dev login'));
    await tester.pumpAndSettle();
    expect(state.user?.email, 'bhakt@example.com');
    expect(
      find.text('bhakt@example.com'),
      findsOneWidget,
      reason: 'back on the profile',
    );
  });

  testWidgets('the profile opens the language page, which comes back', (
    tester,
  ) async {
    final state = await startApp(tester, prefs: {'lang': 'mr'});
    await tester.tap(find.byKey(const Key('profile-button')));
    await tester.pumpAndSettle();
    expect(find.text('मराठी'), findsOneWidget, reason: 'current language');
    await tester.tap(find.byKey(const Key('language-row')));
    await tester.pumpAndSettle();
    expect(find.byType(LanguageScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('language-back')));
    await tester.pumpAndSettle();
    expect(find.byType(LanguageScreen), findsNothing, reason: 'back works');
    await tester.tap(find.byKey(const Key('language-row')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    await tester.tap(find.text('English').first);
    await tester.pumpAndSettle();
    expect(state.lang, 'en');
    expect(find.byType(LanguageScreen), findsNothing);
    expect(find.byType(ProfileScreen), findsOneWidget);
  });
}
