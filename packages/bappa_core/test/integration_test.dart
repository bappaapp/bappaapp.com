// Runs against a live dev API (APP_ENV=dev):
//   BAPPA_API=http://localhost:8080 dart test test/integration_test.dart
// Skipped when BAPPA_API is not set.
import 'dart:io';

import 'package:bappa_core/bappa_core.dart';
import 'package:test/test.dart';

void main() {
  final base = Platform.environment['BAPPA_API'];
  final adminPhone =
      Platform.environment['BAPPA_ADMIN_PHONE'] ?? '+919800000000';

  group('live API', skip: base == null ? 'set BAPPA_API to run' : null, () {
    late BappaApi api;
    setUp(
      () => api = BappaApi(
        ApiClient(baseUrl: base!, deviceId: 'integration-test'),
      ),
    );

    test('languages, strings and etag', () async {
      final langs = await api.languages();
      expect(langs.map((l) => l.code), containsAll(['mr', 'hi', 'en']));
      final first = await api.strings('mr');
      expect(first.strings!.t('home.title'), 'आजचे दर्शन');
      final again = await api.strings('mr', etag: first.etag);
      expect(again.strings, isNull, reason: 'unchanged bundle should be 304');
    });

    test('bootstrap parses', () async {
      final b = await api.bootstrap(
        lang: 'mr',
        region: 'MH',
        appVersion: '0.1.0',
      );
      expect(b.sections, isNotEmpty);
      expect(b.deities.map((d) => d.key), contains('ganesh'));
    });

    test('library shelves and content by category', () async {
      final shelves = await api.library(lang: 'mr');
      expect(shelves.map((s) => s.key), containsAll(['aarti', 'remedy']));
      final aarti = shelves.firstWhere((s) => s.key == 'aarti');
      expect(aarti.filled.map((c) => c.key), contains('ganesh'));
      final items = await api.contentList(
        type: 'aarti',
        category: 'ganesh',
        lang: 'mr',
      );
      expect(items.map((i) => i.slug), contains('sukhkarta-dukhharta'));
    });

    test('darshan by weekday, and for today', () async {
      final monday = await api.darshan(date: '2026-12-14', region: 'MH');
      expect(monday.deity.key, 'shiv');
      expect(monday.weekday, 'mon');
      final today = await api.darshan(region: 'MH');
      expect(today.deity.mantra, isNotEmpty);
    });

    test('content', () async {
      final list = await api.contentList(lang: 'en', type: 'aarti');
      final item = await api.content(list.first.slug, lang: 'en');
      expect(item.original, isNotEmpty);
    });

    test('admin login and documents', () async {
      final code = await api.requestOtp(adminPhone);
      final session = await api.verifyOtp(adminPhone, code!);
      expect(session.user.isStaff, isTrue);
      final docs = await api.configDocuments();
      expect(docs.map((d) => d.key), contains('home_layout'));
      final versions = await api.configVersions('home_layout', 'default');
      expect(versions.where((v) => v.status == 'published'), hasLength(1));
      final table = await api.adminStrings(['en', 'mr']);
      expect(table.keys, contains('home.title'));
      final rec = await api.contentRecord('sukhkarta-dukhharta');
      expect(rec.texts, isNotEmpty);
      await api.saveContent(rec); // round trip: saving unchanged must succeed
    });

    test(
      'biodata maker: catalog, form, save, field errors, photo, delete',
      () async {
        final b = await api.bootstrap(lang: 'mr');
        final catalog = BiodataCatalog.fromBootstrap(b)!;
        final fieldSet = catalog.fieldSet('marathi');
        final schema = await api.form(fieldSet.form);
        expect(schema.fields.map((f) => f.id), contains('devak'));

        final code = await api.requestOtp('+919833333333');
        await api.verifyOtp('+919833333333', code!);

        final draft = Biodata(
          fieldSet: fieldSet.key,
          template: catalog.templates.first.key,
          header: 'ganesh',
          lang: 'mr',
        );
        draft.data.addAll({
          'full_name': 'चाचणी',
          'birth_date': '1998-04-12',
          'contact_phone': '+919833333333',
        });
        expect(schema.validate(draft.data), isEmpty);
        final saved = await api.saveBiodata(draft);
        expect(saved.id, isNotNull);
        expect(saved.isReady, isFalse, reason: 'new biodatas start as drafts');

        // A draft may be saved before the required fields are filled.
        final half = Biodata(
          fieldSet: fieldSet.key,
          template: catalog.templates.first.key,
          header: 'ganesh',
          lang: 'mr',
          data: {'education': 'B.Com'},
        );
        final halfSaved = await api.saveBiodata(half);
        expect(halfSaved.status, Biodata.draft);
        await api.deleteBiodata(halfSaved.id!);

        saved.status = Biodata.ready;
        expect((await api.saveBiodata(saved)).isReady, isTrue);

        saved.data['rashi'] = 'pluto';
        await expectLater(
          api.saveBiodata(saved),
          throwsA(
            isA<ApiException>().having(
              (e) => e.fields['rashi'],
              'rashi error',
              'invalid',
            ),
          ),
        );

        const png = [
          0x89,
          0x50,
          0x4E,
          0x47,
          0x0D,
          0x0A,
          0x1A,
          0x0A,
          0,
          0,
          0,
          0x0D,
          0x49,
          0x48,
          0x44,
          0x52, //
          0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 0x1F, 0x15, 0xC4, 0x89,
        ];
        await api.setBiodataPhoto(saved.id!, png, 'image/png');
        expect(await api.biodataPhoto(saved.id!), isNotNull);
        await api.deleteBiodata(saved.id!);
        expect((await api.biodatas()).where((x) => x.id == saved.id), isEmpty);
      },
    );
  });
}
