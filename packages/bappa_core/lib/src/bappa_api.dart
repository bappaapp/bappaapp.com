import 'dart:typed_data';

import 'api_client.dart';
import 'biodata.dart';
import 'darshan.dart';
import 'library.dart';
import 'models.dart';
import 'panchang.dart';
import 'stories.dart';
import 'strings.dart';

List<T> _list<T>(Object? v, T Function(Map<String, dynamic>) f) =>
    (v as List? ?? const []).map((e) => f(e as Map<String, dynamic>)).toList();

/// Result of a conditional string-bundle download.
class BundleResult {
  const BundleResult(this.strings, this.etag);

  /// Null when the server said the cached bundle is still current (304).
  final Strings? strings;
  final String? etag;
}

/// Typed calls to the BappaApp API, shared by the app and the admin panel.
class BappaApi {
  BappaApi(this.client);

  final ApiClient client;

  // Public app endpoints.

  Future<List<Language>> languages() async => _list(
    (await client.get('/v1/languages'))['languages'],
    Language.fromJson,
  );

  /// Downloads strings for [lang]. Pass the last [etag] to skip unchanged bundles.
  Future<BundleResult> strings(String lang, {String? etag}) async {
    final res = await client.send(
      'GET',
      '/v1/i18n/$lang',
      headers: {'If-None-Match': ?etag},
    );
    if (res.notModified) return BundleResult(null, etag);
    return BundleResult(Strings.fromJson(res.json), res.headers['etag']);
  }

  Future<Bootstrap> bootstrap({
    required String lang,
    String? region,
    String? appVersion,
  }) async => Bootstrap.fromJson(
    await client.get(
      '/v1/bootstrap',
      query: {'lang': lang, 'region': region, 'app_version': appVersion},
    ),
  );

  /// The darshan for [date] (YYYY-MM-DD, the phone's own day), or today in
  /// India when null.
  Future<Darshan> darshan({String? date, String? region, String? lang}) async =>
      Darshan.fromJson(
        await client.get(
          '/v1/darshan',
          query: {'date': date, 'region': region, 'lang': lang},
        ),
      );

  /// The panchang for [date] (YYYY-MM-DD, the phone's own day) at the
  /// [region]'s reference place.
  Future<Panchang> panchang({String? date, String? region}) async =>
      Panchang.fromJson(
        await client.get(
          '/v1/panchang',
          query: {'date': date, 'region': region},
        ),
      );

  /// The day's stories for [date] (YYYY-MM-DD, the phone's own day), or
  /// today in India. Today's darshan is fetched separately.
  Future<List<Story>> stories({String? date}) async {
    final j = await client.get('/v1/stories', query: {'date': date});
    return [
      for (final s in j['stories'] as List? ?? const [])
        Story.fromJson(s as Map<String, dynamic>),
    ];
  }

  Future<List<ContentSummary>> contentList({
    String? type,
    String? category,
    String? deity,
    required String lang,
  }) async => _list(
    (await client.get(
      '/v1/content',
      query: {'type': type, 'category': category, 'deity': deity, 'lang': lang},
    ))['items'],
    ContentSummary.fromJson,
  );

  /// The reading library's shelves, with how many items each one holds.
  Future<List<LibraryShelf>> library({required String lang}) async => _list(
    (await client.get('/v1/library', query: {'lang': lang}))['shelves'],
    LibraryShelf.fromJson,
  );

  Future<ContentItem> content(String slug, {required String lang}) async =>
      ContentItem.fromJson(
        await client.get('/v1/content/$slug', query: {'lang': lang}),
      );

  Future<FormSchema> form(String key) async => FormSchema.fromJson(
    (await client.get('/v1/forms/$key'))['schema'] as Map<String, dynamic>,
  );

  // Biodata maker (needs login).

  Future<List<Biodata>> biodatas() async =>
      _list((await client.get('/v1/biodatas'))['biodatas'], Biodata.fromJson);

  /// Creates [b] when it has no id yet, otherwise updates it.
  Future<Biodata> saveBiodata(Biodata b) async => Biodata.fromJson(
    b.id == null
        ? await client.post('/v1/biodatas', b.toInput())
        : await client.put('/v1/biodatas/${b.id}', b.toInput()),
  );

  Future<void> deleteBiodata(String id) => client.delete('/v1/biodatas/$id');

  Future<Uint8List?> biodataPhoto(String id) =>
      client.getBytes('/v1/biodatas/$id/photo');

  Future<void> setBiodataPhoto(
    String id,
    List<int> bytes,
    String contentType,
  ) => client.putBytes('/v1/biodatas/$id/photo', bytes, contentType);

  Future<void> deleteBiodataPhoto(String id) =>
      client.delete('/v1/biodatas/$id/photo');

  // Login.

  /// How to log in: the Google client ID (empty when Google login is not
  /// set up) and whether the dev email login is there.
  Future<AuthProviders> authProviders() async =>
      AuthProviders.fromJson(await client.get('/v1/auth/providers'));

  /// Logs in with a Google ID token and keeps the session's token on the
  /// client for later calls.
  Future<Session> googleLogin(String idToken) async =>
      _session(await client.post('/v1/auth/google', {'id_token': idToken}));

  /// Logs in by email without Google. Only a dev backend has this.
  Future<Session> devLogin(String email) async =>
      _session(await client.post('/v1/auth/dev', {'email': email}));

  Session _session(Map<String, dynamic> j) {
    final s = Session(
      j['token'] as String,
      User.fromJson(j['user'] as Map<String, dynamic>),
    );
    client.token = s.token;
    return s;
  }

  Future<User> me() async => User.fromJson(await client.get('/v1/me'));

  // Admin panel.

  Future<List<Language>> adminLanguages() async => _list(
    (await client.get('/admin/v1/languages'))['languages'],
    Language.fromJson,
  );

  Future<void> saveLanguage(Language l) =>
      client.put('/admin/v1/languages/${l.code}', l.toJson());

  Future<StringTable> adminStrings(
    List<String> langs, {
    String prefix = '',
  }) async => StringTable.fromJson(
    await client.get(
      '/admin/v1/i18n',
      query: {'langs': langs.join(','), 'prefix': prefix},
    ),
  );

  /// Sets a string; an empty [value] deletes it.
  Future<void> setString(String lang, String key, String value) =>
      client.put('/admin/v1/i18n/$lang/$key', {'value': value});

  Future<List<ConfigSummary>> configDocuments() async => _list(
    (await client.get('/admin/v1/config'))['documents'],
    ConfigSummary.fromJson,
  );

  Future<List<ConfigDocument>> configVersions(
    String key,
    String variant,
  ) async => _list(
    (await client.get('/admin/v1/config/$key/$variant'))['versions'],
    ConfigDocument.fromJson,
  );

  Future<ConfigDocument> createConfigDraft(
    String key,
    String variant, {
    required Map<String, dynamic> scope,
    required Map<String, dynamic> body,
  }) async => ConfigDocument.fromJson(
    await client.post('/admin/v1/config/$key/$variant', {
      'scope': scope,
      'body': body,
    }),
  );

  Future<void> publishConfig(String key, String variant, int version) =>
      client.post('/admin/v1/config/$key/$variant/versions/$version/publish');

  Future<List<ContentSummary>> adminContent({String lang = 'en'}) async =>
      _list(
        (await client.get('/admin/v1/content', query: {'lang': lang}))['items'],
        ContentSummary.fromJson,
      );

  Future<ContentRecord> contentRecord(String slug) async =>
      ContentRecord.fromJson(await client.get('/admin/v1/content/$slug'));

  Future<void> saveContent(ContentRecord r) =>
      client.put('/admin/v1/content/${r.slug}', r.toJson());
}
