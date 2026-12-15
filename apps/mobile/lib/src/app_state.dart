import 'dart:convert';
import 'dart:math';

import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'env.dart';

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

  String t(String key, {Map<String, Object?> vars = const {}, int? count}) =>
      strings.t(key, vars: vars, count: count);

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
