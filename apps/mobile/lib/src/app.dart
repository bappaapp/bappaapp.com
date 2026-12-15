import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'screens/home_shell.dart';
import 'screens/language_screen.dart';
import 'ui/theme.dart';
import 'ui/widgets.dart';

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
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          builder: (context, child) => PhoneFrame(child: child!),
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

/// On wide screens (the web app on a desktop) keeps the app at phone width,
/// centred on a night-sky backdrop, instead of stretching every list across
/// the window.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child});

  static const maxWidth = 480.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= maxWidth + 40) return child;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: Gradients.night),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned(
            left: -160,
            bottom: -160,
            child: Mandala(size: 520, opacity: 0.07),
          ),
          const Positioned(
            right: -120,
            top: -120,
            child: Mandala(size: 380, opacity: 0.07),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Container(
              width: maxWidth,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                boxShadow: const [
                  BoxShadow(color: Colors.black54, blurRadius: 40),
                ],
              ),
              child: MediaQuery(
                data: media.copyWith(
                  size: Size(maxWidth, media.size.height - 32),
                ),
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
