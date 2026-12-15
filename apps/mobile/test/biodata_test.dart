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
  'biodata.watermark': 'बाप्पा ॲप',
  'biodata.my_list': 'माझे बायोडाटा',
  'biodata.new': 'नवीन बायोडाटा',
  'biodata.save': 'जतन करा',
  'biodata.saved': 'जतन झाले',
  'biodata.premium': 'प्रीमियम डिझाइन',
  'biodata.fix_fields': 'चुका दुरुस्त करा',
  'biodata.empty': 'अजून बायोडाटा नाही',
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
            'updated_at': '2026-12-01T10:00:00Z',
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
      expect(find.text('बाप्पा ॲप'), findsOneWidget, reason: 'watermark');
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
  });

  testWidgets('editor validates, locks premium designs and saves', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await startApp(tester);
    await push(tester, const BiodataEditorScreen());

    await tester.tap(find.byKey(const Key('biodata-save')));
    await tester.pumpAndSettle();
    expect(
      find.text('आवश्यक'),
      findsNWidgets(2),
      reason: 'name and birth date are required',
    );
    expect(requests, isNot(contains('POST /v1/biodatas')));

    await tester.tap(find.byKey(const Key('template-classic_maroon')));
    await tester.pumpAndSettle();
    expect(find.text('प्रीमियम डिझाइन'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('field-full_name')),
      'सई पाटील',
    );
    await tester.pumpAndSettle();
    expect(find.text('आवश्यक'), findsOneWidget, reason: 'only birth date left');
  });

  testWidgets('editor saves an existing biodata', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await startApp(tester);
    final b = Biodata(
      fieldSet: 'general',
      template: 'classic_saffron',
      header: 'ganesh',
      lang: 'mr',
      data: {'full_name': 'सई पाटील', 'birth_date': '1999-04-14'},
    );
    await push(tester, BiodataEditorScreen(biodata: b));
    await tester.tap(find.byKey(const Key('biodata-save')));
    await tester.pumpAndSettle();

    expect(requests, contains('POST /v1/biodatas'));
    final sent = bodies['POST /v1/biodatas']! as Map<String, dynamic>;
    expect(sent['template'], 'classic_saffron');
    expect(sent['second_lang'], '');
    expect(sent['data'], {'full_name': 'सई पाटील', 'birth_date': '1999-04-14'});
    expect(find.text('जतन झाले'), findsOneWidget);
  });
}
