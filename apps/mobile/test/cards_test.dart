import 'dart:convert';

import 'package:bappa_core/bappa_core.dart';
import 'package:bappa_mobile/src/app.dart';
import 'package:bappa_mobile/src/app_state.dart';
import 'package:bappa_mobile/src/cards/card_editor_screen.dart';
import 'package:bappa_mobile/src/cards/card_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _strings = {
  'home.create': 'तयार करा',
  'create.greeting': 'शुभेच्छा',
  'create.invite': 'निमंत्रण',
  'card.greetings': 'शुभेच्छा',
  'card.invitations': 'निमंत्रणे',
  'card.occasion.diwali': 'दिवाळी',
  'card.title.diwali': 'दिवाळीच्या हार्दिक शुभेच्छा',
  'card.header.diwali': '॥ शुभ दीपावली ॥',
  'card.msg.diwali.1': 'पहिला संदेश',
  'card.msg.diwali.2': 'दुसरा संदेश',
  'card.occasion.griha_pravesh': 'गृहप्रवेश',
  'card.title.griha_pravesh': 'वास्तुशांती व गृहप्रवेश',
  'card.dear': 'प्रिय {name},',
  'card.with_wishes': 'शुभेच्छुक',
  'card.invited': 'आपणांस सस्नेह निमंत्रण',
  'card.hosts': 'निमंत्रक',
  'card.from': 'यांच्याकडून',
  'card.share': 'शेअर करा',
  'card.fill_required': 'आधी खूण केलेली माहिती भरा',
  'card.design.marigold': 'झेंडू',
  'card.design.night_gold': 'सोनेरी रात्र',
  'form.required': 'आवश्यक',
  'biodata.watermark': 'बाप्पा ॲपवर बनवले',
};

const _catalog = {
  'designs': [
    {
      'key': 'marigold',
      'layout': 'festive',
      'name_key': 'card.design.marigold',
      'colors': {
        'primary': '#C2410C',
        'accent': '#F59E0B',
        'background': '#FFF7E8',
        'text': '#2B1A12',
      },
    },
    {
      'key': 'night_gold',
      'layout': 'night',
      'name_key': 'card.design.night_gold',
      'colors': {
        'primary': '#3A0D2A',
        'accent': '#FBBF24',
        'background': '#170B12',
        'text': '#FFF7E8',
      },
    },
  ],
  'occasions': [
    {
      'key': 'diwali',
      'kind': 'greeting',
      'name_key': 'card.occasion.diwali',
      'title_key': 'card.title.diwali',
      'header_key': 'card.header.diwali',
      'form': 'card_greeting',
      'motif': 'diya',
      'message_keys': ['card.msg.diwali.1', 'card.msg.diwali.2'],
      'designs': ['marigold', 'night_gold'],
    },
    {
      'key': 'griha_pravesh',
      'kind': 'invite',
      'name_key': 'card.occasion.griha_pravesh',
      'title_key': 'card.title.griha_pravesh',
      'form': 'card_invite',
      'motif': 'kalash',
      'designs': ['marigold'],
    },
  ],
};

const _greetingForm = {
  'fields': [
    {'id': 'to_name', 'type': 'text', 'label_key': 'card.to'},
    {'id': 'message', 'type': 'textarea', 'label_key': 'card.message'},
    {
      'id': 'from_name',
      'type': 'text',
      'label_key': 'card.from',
      'required': true,
    },
  ],
};

MockClient fakeBackend() => MockClient((req) async {
  final body = switch (req.url.path) {
    '/v1/i18n/mr' => {'lang': 'mr', 'version': '1', 'strings': _strings},
    '/v1/bootstrap' => {
      'lang': 'mr',
      'languages': const [],
      'flags': const {},
      'home': {
        'sections': [
          {
            'id': 'create',
            'type': 'create_shortcuts',
            'props': {
              'items': ['greeting', 'invite'],
            },
          },
        ],
      },
      'master': {'cards': _catalog},
      'versions': const {},
    },
    '/v1/forms/card_greeting' => {
      'key': 'card_greeting',
      'schema': _greetingForm,
    },
    _ => null,
  };
  if (body == null) {
    return http.Response('{"error":{"code":"not_found","message":"no"}}', 404);
  }
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
});

Future<AppState> startApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'lang': 'mr'});
  final state = AppState(
    api: BappaApi(ApiClient(baseUrl: 'http://test', httpClient: fakeBackend())),
    prefs: await SharedPreferences.getInstance(),
  );
  await tester.pumpWidget(BappaApp(state: state));
  await state.init();
  await tester.pumpAndSettle();
  return state;
}

Widget sheet(CardOccasion o, Map<String, Object?> data) => MaterialApp(
  home: Center(
    child: CardSheet(
      occasion: o,
      design: CardCatalog.fromJson(_catalog).designs.first,
      data: data,
      strings: Strings('mr', _strings),
    ),
  ),
);

void main() {
  final catalog = CardCatalog.fromJson(_catalog);
  final diwali = catalog.ofKind('greeting').single;
  final griha = catalog.ofKind('invite').single;

  testWidgets('greeting card shows the header, title, names and message', (
    tester,
  ) async {
    await tester.pumpWidget(
      sheet(diwali, {
        'to_name': 'सई',
        'message': 'पहिला संदेश',
        'from_name': 'पाटील कुटुंब',
      }),
    );
    expect(find.text('॥ शुभ दीपावली ॥'), findsOneWidget);
    expect(find.text('दिवाळीच्या हार्दिक शुभेच्छा'), findsOneWidget);
    expect(find.text('प्रिय सई,'), findsOneWidget);
    expect(find.text('पहिला संदेश'), findsOneWidget);
    expect(find.text('पाटील कुटुंब'), findsOneWidget);
    expect(find.text('बाप्पा ॲपवर बनवले'), findsOneWidget, reason: 'watermark');
    expect(tester.takeException(), isNull);
  });

  testWidgets('invitation shows date, time, venue and hosts', (tester) async {
    await tester.pumpWidget(
      sheet(griha, {
        'host_names': 'देशमुख परिवार',
        'event_date': '2027-01-24',
        'event_time': '11:30',
        'venue': 'कोथरूड, पुणे',
      }),
    );
    expect(find.text('आपणांस सस्नेह निमंत्रण'), findsOneWidget);
    expect(find.text('24-01-2027 · 11:30'), findsOneWidget);
    expect(find.text('कोथरूड, पुणे'), findsOneWidget);
    expect(find.text('देशमुख परिवार'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home tile opens the greeting maker', (tester) async {
    await startApp(tester);
    await tester.tap(find.text('शुभेच्छा').first);
    await tester.pumpAndSettle();
    expect(find.text('दिवाळी'), findsOneWidget, reason: 'occasion grid');
    expect(
      find.text('गृहप्रवेश'),
      findsNothing,
      reason: 'invitations are on the other tab',
    );
  });

  testWidgets(
    'editor prefills a message, swaps ideas and requires the sender',
    (tester) async {
      final state = await startApp(tester);
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(
            MaterialPageRoute(
              builder: (_) => CardEditorScreen(occasion: diwali),
            ),
          );
      await tester.pumpAndSettle();

      final preview = find.byType(CardSheet);
      expect(
        find.descendant(of: preview, matching: find.text('पहिला संदेश')),
        findsOneWidget,
      );

      await tester.tap(find.text('दुसरा संदेश').last);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: preview, matching: find.text('दुसरा संदेश')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('card-share')));
      await tester.pumpAndSettle();
      expect(
        find.text('आवश्यक'),
        findsOneWidget,
        reason: 'sender name is required',
      );
      expect(find.text('आधी खूण केलेली माहिती भरा'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('field-from_name')),
        'पाटील कुटुंब',
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: preview, matching: find.text('पाटील कुटुंब')),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byKey(const Key('design-night_gold')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('design-night_gold')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<CardSheet>(preview).design.key,
        'night_gold',
        reason: 'design picker switches the preview',
      );
      expect(
        state.prefs.getString('card.remember.from_name'),
        isNull,
        reason: 'saved only when shared',
      );
    },
  );
}
