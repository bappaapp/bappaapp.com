import 'dart:convert';

import 'package:bappa_admin/src/admin_app.dart';
import 'package:bappa_core/bappa_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

AdminSession fakeSession(List<String> roles) {
  final client = MockClient((req) async {
    final body = switch (req.url.path) {
      '/v1/auth/otp/request' => {'sent': true, 'dev_code': '123456'},
      '/v1/auth/otp/verify' => {
        'token': 't',
        'user': {'id': 'u1', 'phone': '+919800000000', 'roles': roles},
      },
      '/admin/v1/languages' => {
        'languages': [
          {
            'code': 'en',
            'name': 'English',
            'native_name': 'English',
            'script': 'Latn',
            'status': 'live',
          },
          {
            'code': 'mr',
            'name': 'Marathi',
            'native_name': 'मराठी',
            'script': 'Deva',
            'status': 'live',
          },
        ],
      },
      '/admin/v1/i18n' => {
        'langs': ['en', 'mr'],
        'keys': ['home.title', 'jap.reset'],
        'values': {
          'home.title': {'en': "Today's darshan", 'mr': 'आजचे दर्शन'},
          'jap.reset': {'en': 'Reset'},
        },
      },
      _ => null,
    };
    if (body == null) {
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
  return AdminSession(
    BappaApi(ApiClient(baseUrl: 'http://test', httpClient: client)),
  );
}

Future<void> logIn(WidgetTester tester, AdminSession session) async {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AdminApp(session: session));
  await tester.enterText(find.byType(TextField), '+919800000000');
  await tester.tap(find.text('Send code'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Log in'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'editor logs in and sees strings with missing translations counted',
    (tester) async {
      final session = fakeSession(['editor']);
      await logIn(tester, session);

      expect(session.loggedIn, isTrue);
      expect(
        find.text('Config'),
        findsOneWidget,
        reason: 'editors manage config',
      );
      expect(find.text('home.title'), findsOneWidget);
      expect(find.text('2 keys, 1 missing in mr'), findsOneWidget);
    },
  );

  testWidgets('translator does not see config', (tester) async {
    await logIn(tester, fakeSession(['translator']));
    expect(find.text('Strings'), findsOneWidget);
    expect(find.text('Config'), findsNothing);
  });

  testWidgets('a user without a staff role cannot log in', (tester) async {
    final session = fakeSession([]);
    await logIn(tester, session);
    expect(session.loggedIn, isFalse);
    expect(find.textContaining('no admin access'), findsOneWidget);
  });
}
