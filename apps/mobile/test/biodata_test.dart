import 'dart:convert';

import 'package:bappa_core/bappa_core.dart';
import 'package:bappa_mobile/src/app.dart';
import 'package:bappa_mobile/src/app_state.dart';
import 'package:bappa_mobile/src/biodata/biodata_editor_screen.dart';
import 'package:bappa_mobile/src/biodata/biodata_list_screen.dart';
import 'package:bappa_mobile/src/biodata/biodata_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _mr = {
  'biodata.sheet_title': 'बायोडाटा',
  'biodata.section.personal': 'वैयक्तिक माहिती',
  'biodata.section.horoscope': 'पत्रिका',
  'biodata.full_name': 'पूर्ण नाव',
  'biodata.birth_date': 'जन्म तारीख',
  'biodata.rashi': 'रास',
  'biodata.kul_devta': 'कुलदैवत',
  'biodata.education': 'शिक्षण',
  'rashi.mesh': 'मेष',
  'biodata.header.kuldevta': '॥ श्री {name} प्रसन्न ॥',
  'biodata.header.shri': '॥ श्री ॥',
  'biodata.header.ganesh': '॥ श्री गणेशाय नमः ॥',
  'biodata.made_with': '{site} वर बनवले',
  'biodata.step_of': 'पायरी {n} / {total}',
  'biodata.step.style': 'स्टाइल',
  'biodata.use_style': 'ही स्टाइल वापरा',
  'biodata.my_list': 'माझे बायोडाटा',
  'biodata.new': 'नवीन बायोडाटा',
  'biodata.save': 'जतन करा',
  'biodata.saved': 'जतन झाले',
  'biodata.premium': 'प्रीमियम डिझाइन',
  'biodata.fix_fields': 'चुका दुरुस्त करा',
  'biodata.empty': 'अजून बायोडाटा नाही',
  'biodata.save_draft': 'मसुदा जतन करा',
  'biodata.draft_saved': 'मसुदा जतन झाला',
  'biodata.draft': 'मसुदा',
  'biodata.next_design': 'पुढे: डिझाइन निवडा',
  'biodata.ready': 'तयार आहे',
  'biodata.leave_title': 'बदल जतन करायचे?',
  'auth.why': 'लॉगिन आवश्यक',
  'form.required': 'आवश्यक',
};

const _en = {
  'biodata.sheet_title': 'Biodata',
  'biodata.section.personal': 'Personal details',
  'biodata.section.horoscope': 'Horoscope',
  'biodata.full_name': 'Full name',
  'biodata.birth_date': 'Date of birth',
  'biodata.rashi': 'Rashi',
  'biodata.kul_devta': 'Kul devta',
  'biodata.education': 'Education',
  'rashi.mesh': 'Mesh (Aries)',
};

const _schema = {
  'fields': [
    {
      'id': 'full_name',
      'type': 'text',
      'label_key': 'biodata.full_name',
      'section_key': 'biodata.section.personal',
      'required': true,
    },
    {
      'id': 'birth_date',
      'type': 'date',
      'label_key': 'biodata.birth_date',
      'section_key': 'biodata.section.personal',
      'required': true,
    },
    {
      'id': 'education',
      'type': 'text',
      'label_key': 'biodata.education',
      'section_key': 'biodata.section.personal',
    },
    {
      'id': 'rashi',
      'type': 'select',
      'label_key': 'biodata.rashi',
      'section_key': 'biodata.section.horoscope',
      'options': ['mesh'],
      'option_label_prefix': 'rashi',
    },
    {
      'id': 'kul_devta',
      'type': 'text',
      'label_key': 'biodata.kul_devta',
      'section_key': 'biodata.section.horoscope',
    },
  ],
};

const _catalog = {
  'field_sets': [
    {
      'key': 'general',
      'form': 'biodata',
      'name_key': 'biodata.fieldset.general',
    },
  ],
  'templates': [
    {
      'key': 'classic_saffron',
      'layout': 'classic',
      'name_key': 'biodata.template.classic_saffron',
      'colors': {
        'primary': '#B33F00',
        'accent': '#F59E0B',
        'background': '#FFFBF2',
        'text': '#2B1A0E',
      },
    },
    {
      'key': 'classic_maroon',
      'layout': 'classic',
      'name_key': 'biodata.template.classic_maroon',
      'premium': true,
      'colors': {
        'primary': '#7A1020',
        'accent': '#D4A017',
        'background': '#FFF8F0',
        'text': '#2B1A0E',
      },
    },
  ],
  'headers': [
    {
      'key': 'ganesh',
      'label_key': 'biodata.header_option.ganesh',
      'text_key': 'biodata.header.ganesh',
    },
    {
      'key': 'kuldevta',
      'label_key': 'biodata.header_option.kuldevta',
      'text_key': 'biodata.header.kuldevta',
    },
  ],
};

/// Requests the fake backend received, as "METHOD /path".
final requests = <String>[];
final bodies = <String, Object?>{};

MockClient fakeBackend() => MockClient((req) async {
  requests.add('${req.method} ${req.url.path}');
  if (req.body.isNotEmpty) {
    bodies['${req.method} ${req.url.path}'] = jsonDecode(req.body);
  }
  Object body;
  switch ('${req.method} ${req.url.path}') {
    case 'GET /v1/i18n/mr':
      body = {'lang': 'mr', 'version': '1', 'strings': _mr};
    case 'GET /v1/i18n/en':
      body = {'lang': 'en', 'version': '1', 'strings': _en};
    case 'GET /v1/bootstrap':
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
        'flags': {'biodata': true},
        'home': {'sections': const []},
        'master': {'biodata': _catalog},
        'versions': const {},
      };
    case 'GET /v1/forms/biodata':
      body = {'key': 'biodata', 'schema': _schema};
    case 'GET /v1/biodatas':
      body = {
        'biodatas': [
          {
            'id': 'b1',
            'field_set': 'general',
            'template': 'classic_saffron',
            'header': 'ganesh',
            'lang': 'mr',
            'second_lang': '',
            'data': {'full_name': 'सई पाटील'},
            'has_photo': false,
            'status': 'ready',
            'updated_at': '2026-12-01T10:00:00Z',
          },
          {
            'id': 'b3',
            'field_set': 'general',
            'template': 'classic_saffron',
            'header': 'ganesh',
            'lang': 'mr',
            'data': {'full_name': 'अर्धा बायोडाटा'},
            'has_photo': false,
            'status': 'draft',
            'updated_at': '2026-12-02T10:00:00Z',
          },
        ],
      };
    case 'POST /v1/biodatas':
      body = {
        ...(bodies['POST /v1/biodatas']! as Map<String, dynamic>),
        'id': 'b2',
        'has_photo': false,
        'updated_at': '2026-12-16T10:00:00Z',
      };
    case 'PUT /v1/biodatas/b2':
      body = {
        ...(bodies['PUT /v1/biodatas/b2']! as Map<String, dynamic>),
        'id': 'b2',
        'has_photo': false,
        'updated_at': '2026-12-16T11:00:00Z',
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

Future<AppState> startApp(WidgetTester tester, {bool loggedIn = true}) async {
  requests.clear();
  bodies.clear();
  SharedPreferences.setMockInitialValues({
    'lang': 'mr',
    if (loggedIn) 'auth.token': 't',
    if (loggedIn)
      'auth.user': jsonEncode({
        'id': 'u1',
        'phone': '+919800000001',
        'roles': <String>[],
      }),
  });
  final state = AppState(
    api: BappaApi(ApiClient(baseUrl: 'http://test', httpClient: fakeBackend())),
    prefs: await SharedPreferences.getInstance(),
  );
  await tester.pumpWidget(BappaApp(state: state));
  await state.init();
  await tester.pumpAndSettle();
  return state;
}

Future<void> push(WidgetTester tester, Widget screen) async {
  final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
  nav.push(MaterialPageRoute(builder: (_) => screen));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'sheet shows bilingual labels, option labels and the kuldevta line',
    (tester) async {
      final b = Biodata(
        fieldSet: 'general',
        template: 'classic_saffron',
        header: 'kuldevta',
        lang: 'mr',
        secondLang: 'en',
        data: {
          'full_name': 'सई पाटील',
          'birth_date': '1999-04-14',
          'rashi': 'mesh',
          'kul_devta': 'खंडोबा',
        },
      );
      final catalog = BiodataCatalog.fromJson(_catalog);
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: BiodataSheet(
              biodata: b,
              schema: FormSchema.fromJson(_schema),
              template: catalog.template(b.template),
              header: catalog.header(b.header),
              strings: Strings('mr', _mr),
              second: Strings('en', _en),
            ),
          ),
        ),
      );

      expect(find.text('॥ श्री खंडोबा प्रसन्न ॥'), findsOneWidget);
      expect(
        find.text('सई पाटील'),
        findsOneWidget,
        reason: 'name is the headline',
      );
      expect(
        find.text('पूर्ण नाव / Full name'),
        findsNothing,
        reason: 'name is not repeated as a row',
      );
      expect(find.text('जन्म तारीख / Date of birth'), findsOneWidget);
      expect(find.text('14-04-1999'), findsOneWidget);
      expect(find.text('मेष / Mesh (Aries)'), findsOneWidget);
      expect(
        find.text('शिक्षण / Education'),
        findsNothing,
        reason: 'empty fields are skipped',
      );
      expect(
        find.text('bappaapp.com वर बनवले'),
        findsOneWidget,
        reason: 'made-with note at the foot',
      );
      expect(tester.takeException(), isNull, reason: 'no overflow');
    },
  );

  testWidgets('list needs login', (tester) async {
    await startApp(tester, loggedIn: false);
    await push(tester, const BiodataListScreen());
    expect(find.text('लॉगिन आवश्यक'), findsOneWidget);
    expect(requests, isNot(contains('GET /v1/biodatas')));
  });

  testWidgets('list shows saved biodatas', (tester) async {
    await startApp(tester);
    await push(tester, const BiodataListScreen());
    expect(find.text('सई पाटील'), findsOneWidget);
    expect(find.text('नवीन बायोडाटा'), findsOneWidget, reason: 'new button');
    expect(
      find.textContaining('मसुदा', findRichText: true),
      findsOneWidget,
      reason: 'only the half-filled one is marked as a draft',
    );
  });

  void tallView(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
  }

  Map<String, dynamic> lastSaved() =>
      bodies['POST /v1/biodatas']! as Map<String, dynamic>;

  testWidgets('details: one section per step; next checks only that section', (
    tester,
  ) async {
    tallView(tester);
    await startApp(tester);
    await push(tester, const BiodataEditorScreen());

    expect(find.text('पायरी 1 / 4'), findsOneWidget, reason: '2 sections');
    expect(find.byKey(const Key('field-full_name')), findsOneWidget);
    expect(
      find.byKey(const Key('field-rashi')),
      findsNothing,
      reason: 'horoscope is its own step',
    );

    await tester.tap(find.byKey(const Key('biodata-next')));
    await tester.pumpAndSettle();
    expect(
      find.text('आवश्यक'),
      findsNWidgets(2),
      reason: 'name and birth date are needed before moving on',
    );
    expect(find.text('पायरी 1 / 4'), findsOneWidget, reason: 'stays put');
    expect(requests, isNot(contains('POST /v1/biodatas')));

    await tester.enterText(find.byKey(const Key('field-education')), 'B.Com');
    await tester.tap(find.byKey(const Key('biodata-save')));
    await tester.pumpAndSettle();
    expect(requests, contains('POST /v1/biodatas'));
    expect(lastSaved()['status'], 'draft');
    expect(lastSaved()['data'], {'education': 'B.Com'});
    expect(find.text('मसुदा जतन झाला'), findsOneWidget);
  });

  testWidgets('completing the details saves; styles swipe, premium is locked', (
    tester,
  ) async {
    tallView(tester);
    await startApp(tester);
    final b = Biodata(
      fieldSet: 'general',
      template: 'classic_saffron',
      header: 'ganesh',
      lang: 'mr',
      data: {'full_name': 'सई पाटील', 'birth_date': '1999-04-14'},
    );
    await push(tester, BiodataEditorScreen(biodata: b));

    await tester.tap(find.byKey(const Key('biodata-next')));
    await tester.pumpAndSettle();
    expect(find.text('पायरी 2 / 4'), findsOneWidget);
    expect(find.byKey(const Key('field-rashi')), findsOneWidget);
    expect(requests, isNot(contains('POST /v1/biodatas')));

    // Back goes to the previous section, not out of the screen.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('पायरी 1 / 4'), findsOneWidget);
    await tester.tap(find.byKey(const Key('biodata-next')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('biodata-next')));
    await tester.pumpAndSettle();
    expect(
      lastSaved()['status'],
      'ready',
      reason: 'saved once the details are complete',
    );
    expect(find.text('पायरी 3 / 4'), findsOneWidget);
    expect(find.byKey(const Key('style-pages')), findsOneWidget);
    expect(find.byKey(const Key('template-classic_saffron')), findsOneWidget);

    await tester.drag(
      find.byKey(const Key('style-pages')),
      const Offset(-400, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('प्रीमियम डिझाइन'), findsWidgets, reason: 'locked');
    final finish = tester.widget<ButtonStyleButton>(
      find.byKey(const Key('biodata-finish')),
    );
    expect(finish.onPressed, isNull, reason: 'a locked style cannot be used');

    await tester.ensureVisible(find.byKey(const Key('header-kuldevta')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('header-kuldevta')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('style-pages')),
      const Offset(400, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('biodata-finish')));
    await tester.pumpAndSettle();
    final update = bodies['PUT /v1/biodatas/b2']! as Map<String, dynamic>;
    expect(update['status'], 'ready', reason: 'the style choice is saved');
    expect(update['header'], 'kuldevta');
    expect(update['template'], 'classic_saffron');
    expect(find.byKey(const Key('biodata-share-image')), findsOneWidget);
    expect(find.text('तयार आहे'), findsOneWidget);
    expect(find.text('bappaapp.com वर बनवले'), findsOneWidget);
  });

  testWidgets(
    'a finished biodata opens on share and its details can be edited',
    (tester) async {
      tallView(tester);
      await startApp(tester);
      final b = Biodata(
        fieldSet: 'general',
        template: 'classic_saffron',
        header: 'ganesh',
        lang: 'mr',
        status: Biodata.ready,
        data: {'full_name': 'सई पाटील', 'birth_date': '1999-04-14'},
      );
      await push(tester, BiodataEditorScreen(biodata: b));
      expect(find.byKey(const Key('biodata-share-image')), findsOneWidget);

      await tester.tap(find.byKey(const Key('step-0')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('field-education')), 'MBA');
      await tester.tap(find.byKey(const Key('biodata-save')));
      await tester.pumpAndSettle();
      expect(
        lastSaved()['status'],
        'ready',
        reason: 'still complete, so it stays finished',
      );
      expect(lastSaved()['data'], containsPair('education', 'MBA'));
    },
  );

  testWidgets('leaving with unsaved changes offers to keep a draft', (
    tester,
  ) async {
    tallView(tester);
    await startApp(tester);
    await push(tester, const BiodataEditorScreen());
    await tester.enterText(find.byKey(const Key('field-education')), 'B.Com');
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('बदल जतन करायचे?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('leave-save')));
    await tester.pumpAndSettle();
    expect(lastSaved()['status'], 'draft');
    expect(find.byType(BiodataEditorScreen), findsNothing, reason: 'closed');
  });
}
