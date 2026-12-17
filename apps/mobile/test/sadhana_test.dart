import 'package:bappa_core/bappa_core.dart';
import 'package:bappa_mobile/src/app_state.dart';
import 'package:bappa_mobile/src/sadhana/dhyan_screen.dart';
import 'package:bappa_mobile/src/sadhana/pranayam_screen.dart';
import 'package:bappa_mobile/src/sadhana/sadhana_kit.dart';
import 'package:bappa_mobile/src/sadhana/surya_namaskar_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _strings = {
  'sadhana.minutes.other': '{count} मिनिटे',
  'sadhana.start': 'सुरू करा',
  'sadhana.paused': 'थांबवले आहे',
  'pranayam.cue.in': 'श्वास घ्या',
  'pranayam.cue.out': 'श्वास सोडा',
  'pranayam.cue.in_left': 'डावीकडून श्वास घ्या',
  'pranayam.cue.out_right': 'उजवीकडून सोडा',
  'pranayam.round': 'फेरी {n} / {of}',
  'pranayam.done': 'प्राणायाम पूर्ण',
  'surya.round': 'फेरी {n} / {of}',
  'surya.done.other': '{count} सूर्यनमस्कार पूर्ण',
  'surya.asana.pranamasana': 'प्रणामासन',
  'surya.asana.hasta_uttanasana': 'हस्त उत्तानासन',
  'dhyan.done': 'ध्यान पूर्ण',
  'dhyan.today.other': 'आज {count} मिनिटे ध्यान',
};

Future<AppState> _open(WidgetTester tester, Widget screen) async {
  Bell.enabled = false;
  SharedPreferences.setMockInitialValues({'lang': 'mr'});
  final state = AppState(
    api: BappaApi(
      ApiClient(
        baseUrl: 'http://test',
        httpClient: MockClient((_) async => http.Response('{}', 404)),
      ),
    ),
    prefs: await SharedPreferences.getInstance(),
  );
  state.strings = Strings('mr', _strings);
  await tester.pumpWidget(
    AppScope(
      state: state,
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
  return state;
}

void main() {
  test('a breath session knows its step, progress and round', () {
    final anulom = PranayamPattern.all.firstWhere((p) => p.key == 'anulom');
    expect(anulom.roundSeconds, 20);
    expect(anulom.rhythm, '4 · 6 · 4 · 6');
    expect(breathAt(anulom, 0), (step: 0, t: 0.0, round: 0));
    expect(breathAt(anulom, 5), (step: 1, t: 1 / 6, round: 0));
    expect(breathAt(anulom, 21), (step: 0, t: 0.25, round: 1));
  });

  testWidgets('pranayam guides each breath and pauses on a tap', (
    tester,
  ) async {
    await _open(tester, const PranayamScreen());
    await tester.tap(find.byKey(const Key('pranayam-anulom')));
    await tester.tap(find.text('3 मिनिटे'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sadhana-start')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('डावीकडून श्वास घ्या'), findsOneWidget);
    expect(find.text('फेरी 1 / 9'), findsOneWidget, reason: '180 s / 20 s');
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('उजवीकडून सोडा'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pranayam-session')));
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('थांबवले आहे'), findsOneWidget);
    expect(find.text('उजवीकडून सोडा'), findsOneWidget, reason: 'held still');

    await tester.tap(find.byKey(const Key('pranayam-session')));
    await tester.pump(); // the clock starts again on this frame
    await tester.pump(const Duration(minutes: 3));
    await tester.pump();
    expect(find.text('प्राणायाम पूर्ण'), findsOneWidget);
  });

  testWidgets('surya namaskar walks the twelve steps and counts rounds', (
    tester,
  ) async {
    await _open(tester, const SuryaNamaskarScreen());
    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sadhana-start')));
    await tester.pump();
    expect(find.text('ॐ मित्राय नमः'), findsOneWidget);
    expect(find.text('प्रणामासन'), findsOneWidget);
    expect(find.text('फेरी 1 / 1'), findsOneWidget);

    // It moves on by itself...
    await tester.pump(
      const Duration(seconds: SuryaNamaskarScreen.pace, milliseconds: 1),
    );
    await tester.pump();
    expect(find.text('ॐ रवये नमः'), findsOneWidget);
    expect(find.text('हस्त उत्तानासन'), findsOneWidget);

    // ...or by hand, and back.
    await tester.tap(find.byKey(const Key('surya-auto')));
    await tester.tap(find.byKey(const Key('surya-next')));
    await tester.pump();
    expect(find.text('ॐ सूर्याय नमः'), findsOneWidget);
    await tester.tap(find.byKey(const Key('surya-previous')));
    await tester.pump();
    expect(find.text('ॐ रवये नमः'), findsOneWidget);

    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byKey(const Key('surya-next')));
      await tester.pump();
    }
    expect(find.text('ॐ भास्कराय नमः'), findsOneWidget);
    await tester.tap(find.byKey(const Key('surya-next')));
    await tester.pump();
    expect(find.text('1 सूर्यनमस्कार पूर्ण'), findsOneWidget);
  });

  testWidgets('dhyan counts down, ends with the minutes added to today', (
    tester,
  ) async {
    final state = await _open(tester, const DhyanScreen());
    await tester.tap(find.text('5 मिनिटे'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sadhana-start')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('04:59'), findsOneWidget);
    await tester.pump(const Duration(minutes: 5));
    await tester.pumpAndSettle();
    expect(find.text('ध्यान पूर्ण'), findsOneWidget);
    expect(dhyanMinutesToday(state), 5);
    expect(find.text('आज 5 मिनिटे ध्यान'), findsOneWidget);
  });
}
