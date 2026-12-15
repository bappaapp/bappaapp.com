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
  });
}
