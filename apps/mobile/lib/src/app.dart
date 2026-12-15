import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'screens/home_shell.dart';
import 'screens/language_screen.dart';

const saffron = Color(0xFFFF9933);

class BappaApp extends StatelessWidget {
  const BappaApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          title: state.t('app.name'),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: saffron),
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: saffron,
              brightness: Brightness.dark,
            ),
          ),
          home: !state.ready
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : state.lang == null
              ? const LanguageScreen()
              : const HomeShell(),
        ),
      ),
    );
  }
}
