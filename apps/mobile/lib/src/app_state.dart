import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth/google_auth.dart';
import 'env.dart';
import 'ui/dates.dart';

/// App-wide state: chosen language, UI strings and the server config.
///
/// Strings and config are cached on the device, so the app opens instantly
/// and keeps working offline (NFR-3, NFR-4); fresh copies load in the background.
class AppState extends ChangeNotifier {
  AppState({required this.api, required this.prefs, this.region = 'MH'});

  final BappaApi api;
  final SharedPreferences prefs;
  final String region;

  /// Selected bottom-navigation tab, so sections can jump to another tab.
  final tab = ValueNotifier<int>(0);
  late final jap = JapCounter(prefs);

  bool ready = false;
  String? lang;
  Strings strings = Strings.empty();
  Bootstrap? config;
  Object? error;

  /// The logged-in user, or null. Browsing works without login; saving needs it.
  User? user;
  bool get loggedIn => user != null;

  final Map<String, Strings> _bundles = {};

  BiodataCatalog? get biodataCatalog =>
      config == null ? null : BiodataCatalog.fromBootstrap(config!);

  CardCatalog? get cardCatalog =>
      config == null ? null : CardCatalog.fromBootstrap(config!);

  SantCatalog? get santCatalog =>
      config == null ? null : SantCatalog.fromBootstrap(config!);

  String t(String key, {Map<String, Object?> vars = const {}, int? count}) =>
      strings.t(key, vars: vars, count: count);

  /// Today's darshan, for the phone's own date. Cached so the home screen
  /// shows it at once and offline.
  Darshan? darshan;
  bool _darshanLoading = false;

  String get _today => isoDate(DateTime.now());

  void _loadCachedDarshan() {
    final raw = prefs.getString('darshan');
    if (raw == null) return;
    try {
      final d = Darshan.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (d.date == _today) darshan = d;
    } catch (_) {}
  }

  /// Fetches today's darshan; quietly keeps the cached one on failure.
  Future<void> loadDarshan() async {
    if (_darshanLoading) return;
    _darshanLoading = true;
    try {
      final d = await api.darshan(date: _today, region: region, lang: lang);
      darshan = d;
      await prefs.setString('darshan', jsonEncode(d.toJson()));
      notifyListeners();
    } catch (_) {
    } finally {
      _darshanLoading = false;
    }
  }

  /// Loads a new darshan when the day has turned over since the last one.
  /// Retries at most once a minute so an offline home screen stays quiet.
  void ensureDarshanFresh() {
    if (darshan?.date == _today) return;
    final now = DateTime.now();
    final last = _darshanTriedAt;
    if (last != null && now.difference(last) < const Duration(minutes: 1)) {
      return;
    }
    _darshanTriedAt = now;
    loadDarshan();
  }

  DateTime? _darshanTriedAt;

  /// Today's panchang, for the phone's own date. Cached like the darshan,
  /// so the home card shows at once and offline.
  Panchang? panchang;
  bool _panchangLoading = false;
  DateTime? _panchangTriedAt;

  void _loadCachedPanchang() {
    final raw = prefs.getString('panchang');
    if (raw == null) return;
    try {
      final p = Panchang.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (p.date == _today) panchang = p;
    } catch (_) {}
  }

  /// Loads today's panchang unless it is already here; retries at most once
  /// a minute, so an offline home screen stays quiet.
  Future<void> ensurePanchangFresh() async {
    if (panchang?.date == _today || _panchangLoading) return;
    final now = DateTime.now();
    final last = _panchangTriedAt;
    if (last != null && now.difference(last) < const Duration(minutes: 1)) {
      return;
    }
    _panchangTriedAt = now;
    _panchangLoading = true;
    try {
      final p = await api.panchang(date: _today, region: region);
      panchang = p;
      await prefs.setString('panchang', jsonEncode(p.toJson()));
      notifyListeners();
    } catch (_) {
    } finally {
      _panchangLoading = false;
    }
  }

  /// Today's stories (suvichar, motivation, abhang), held for the day. Not
  /// cached on the device yet; they load with the home screen.
  List<Story>? stories;
  String? _storiesDate;
  DateTime? _storiesTriedAt;
  bool _storiesLoading = false;

  /// Loads today's stories unless they are already here; retries at most
  /// once a minute, so an offline home screen stays quiet.
  Future<void> ensureStoriesFresh() async {
    final today = _today;
    if (_storiesDate == today || _storiesLoading) return;
    final now = DateTime.now();
    final last = _storiesTriedAt;
    if (last != null && now.difference(last) < const Duration(minutes: 1)) {
      return;
    }
    _storiesTriedAt = now;
    _storiesLoading = true;
    try {
      stories = await api.stories(date: today);
      _storiesDate = today;
      notifyListeners();
    } catch (_) {
    } finally {
      _storiesLoading = false;
    }
  }

  /// Which of today's stories have been watched, by id ("darshan" or the
  /// story's kind), so their rings turn grey.
  Set<String> get seenStories {
    final raw = prefs.getString('stories.seen') ?? '';
    final (date, ids) = raw.contains('|')
        ? (raw.split('|')[0], raw.split('|')[1])
        : ('', '');
    return date == _today && ids.isNotEmpty ? ids.split(',').toSet() : {};
  }

  void markStorySeen(String id) {
    final seen = seenStories;
    if (!seen.add(id)) return;
    prefs.setString('stories.seen', '$_today|${seen.join(',')}');
    notifyListeners();
  }

  Future<void> init() async {
    var deviceId = prefs.getString('device_id');
    if (deviceId == null) {
      final r = Random.secure();
      deviceId = List.generate(
        16,
        (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      await prefs.setString('device_id', deviceId);
    }
    api.client.deviceId = deviceId;

    final token = prefs.getString('auth.token');
    final savedUser = prefs.getString('auth.user');
    if (token != null && savedUser != null) {
      api.client.token = token;
      user = User.fromJson(jsonDecode(savedUser) as Map<String, dynamic>);
    }

    _loadCachedDarshan();
    _loadCachedPanchang();
    lang = prefs.getString('lang');
    if (lang != null) {
      _loadCached(lang!);
      ready = true;
      notifyListeners();
      await refresh();
    } else {
      ready = true;
      notifyListeners();
    }
  }

  Future<void> chooseLanguage(String code) async {
    lang = code;
    await prefs.setString('lang', code);
    _loadCached(code);
    notifyListeners();
    await refresh();
  }

  Future<void> signIn(Session s) async {
    api.client.token = s.token;
    user = s.user;
    await prefs.setString('auth.token', s.token);
    await prefs.setString('auth.user', jsonEncode(s.user.toJson()));
    notifyListeners();
  }

  /// Logs out, for example when the server says the token has expired.
  Future<void> signOut() async {
    unawaited(GoogleAuth.signOut());
    api.client.token = null;
    user = null;
    await prefs.remove('auth.token');
    await prefs.remove('auth.user');
    notifyListeners();
  }

  /// Strings for any language, such as a biodata's second language.
  /// Uses the device cache when the network is down.
  Future<Strings> stringsFor(String code) async {
    if (code == lang) return strings;
    final known = _bundles[code];
    if (known != null) return known;
    final cached = prefs.getString('strings.$code');
    try {
      final res = await api.strings(
        code,
        etag: cached != null ? prefs.getString('strings_etag.$code') : null,
      );
      if (res.strings != null) {
        await prefs.setString(
          'strings.$code',
          jsonEncode(res.strings!.toJson()),
        );
        if (res.etag != null) {
          await prefs.setString('strings_etag.$code', res.etag!);
        }
        return _bundles[code] = res.strings!;
      }
    } catch (_) {
      if (cached == null) rethrow;
    }
    return _bundles[code] = Strings.fromJson(
      jsonDecode(cached!) as Map<String, dynamic>,
    );
  }

  /// A server-defined form, cached for offline use.
  Future<FormSchema> formFor(String key) async {
    try {
      final raw = await api.client.get('/v1/forms/$key');
      await prefs.setString('form.$key', jsonEncode(raw['schema']));
      return FormSchema.fromJson(raw['schema'] as Map<String, dynamic>);
    } catch (_) {
      final cached = prefs.getString('form.$key');
      if (cached == null) rethrow;
      return FormSchema.fromJson(jsonDecode(cached) as Map<String, dynamic>);
    }
  }

  /// Downloads strings (only if changed) and config, and caches both.
  Future<void> refresh() async {
    final code = lang;
    if (code == null) return;
    final darshanDone = loadDarshan();
    try {
      final hasCache = prefs.containsKey('strings.$code');
      final res = await api.strings(
        code,
        etag: hasCache ? prefs.getString('strings_etag.$code') : null,
      );
      if (res.strings != null) {
        strings = res.strings!;
        await prefs.setString('strings.$code', jsonEncode(strings.toJson()));
        if (res.etag != null) {
          await prefs.setString('strings_etag.$code', res.etag!);
        }
      }
      final raw = await api.client.get(
        '/v1/bootstrap',
        query: {'lang': code, 'region': region, 'app_version': appVersion},
      );
      config = Bootstrap.fromJson(raw);
      await prefs.setString('bootstrap.$code', jsonEncode(raw));
      error = null;
    } catch (e) {
      error = e;
    }
    await darshanDone;
    notifyListeners();
  }

  void _loadCached(String code) {
    final s = prefs.getString('strings.$code');
    final b = prefs.getString('bootstrap.$code');
    strings = s != null
        ? Strings.fromJson(jsonDecode(s) as Map<String, dynamic>)
        : Strings(code, const {});
    config = b != null
        ? Bootstrap.fromJson(jsonDecode(b) as Map<String, dynamic>)
        : null;
  }

  @override
  void dispose() {
    tab.dispose();
    jap.dispose();
    super.dispose();
  }
}

/// Naam-jap counter (FR-3.3): today's count and a lifetime total, kept on the device.
class JapCounter extends ChangeNotifier {
  JapCounter(this._prefs) {
    if (_prefs.getString('jap.date') != _today) {
      _prefs.setString('jap.date', _today);
      _prefs.setInt('jap.today', 0);
    }
  }

  final SharedPreferences _prefs;
  static const malaSize = 108;

  static String get _today => DateTime.now().toIso8601String().substring(0, 10);

  int get today => _prefs.getInt('jap.today') ?? 0;
  int get lifetime => _prefs.getInt('jap.lifetime') ?? 0;
  int get malas => today ~/ malaSize;
  int get beadInMala => today % malaSize;

  void increment() {
    if (_prefs.getString('jap.date') != _today) {
      _prefs.setString('jap.date', _today);
      _prefs.setInt('jap.today', 0);
    }
    _prefs.setInt('jap.today', today + 1);
    _prefs.setInt('jap.lifetime', lifetime + 1);
    notifyListeners();
  }

  void resetToday() {
    _prefs.setInt('jap.today', 0);
    notifyListeners();
  }
}

/// Makes [AppState] available to the widget tree and rebuilds on change.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// For callbacks: reads the state without rebuilding when it changes.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
