import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/app.dart';
import 'src/app_state.dart';
import 'src/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final state = AppState(
    api: BappaApi(ApiClient(baseUrl: apiBaseUrl())),
    prefs: prefs,
  );
  runApp(BappaApp(state: state));
  await state.init();
}
