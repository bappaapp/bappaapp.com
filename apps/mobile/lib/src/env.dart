import 'package:flutter/foundation.dart';

/// Set with --dart-define=API_BASE_URL=https://api.example.com
const _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

/// The backend address. Without API_BASE_URL it points at a local dev server;
/// the Android emulator reaches the host machine through 10.0.2.2.
String apiBaseUrl() {
  if (_apiBaseUrl.isNotEmpty) return _apiBaseUrl;
  return !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? 'http://10.0.2.2:8080'
      : 'http://localhost:8080';
}

const appVersion = '0.1.0';

/// The app's name. A brand, so it is the same in every language.
const appName = 'BappaApp';
