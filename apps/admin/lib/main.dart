import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import 'src/admin_app.dart';

/// Set with --dart-define=API_BASE_URL=https://api.example.com
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:8080',
);

void main() {
  runApp(
    AdminApp(session: AdminSession(BappaApi(ApiClient(baseUrl: apiBaseUrl)))),
  );
}
