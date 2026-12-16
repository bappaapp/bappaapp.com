import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'async_view.dart';

/// The language picker (FR-3.1): on first launch, and from the profile, where
/// it has a back button, marks the current language and closes once one is
/// picked. Shows each language in its own script.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final nav = Navigator.of(context);
    final pushed = nav.canPop();
    return Scaffold(
      backgroundColor: Palette.night,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: Gradients.dusk),
        child: Stack(
          children: [
            const Positioned(
              top: -120,
              left: 0,
              right: 0,
              child: Center(child: Mandala(size: 460, opacity: 0.12)),
            ),
            SafeArea(
              child: Column(
                children: [
                  // A top bar of its own, above the list, so the list
                  // cannot cover the button and swallow its taps.
                  if (pushed)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton.filled(
                          key: const Key('language-back'),
                          onPressed: nav.pop,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.16,
                            ),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: Theme.of(context).colorScheme
                            .copyWith(onSurface: Colors.white),
                      ),
                      child: AsyncView<List<Language>>(
                        load: app.api.languages,
                        builder: (context, langs) => ListView(
                          padding: EdgeInsets.fromLTRB(
                            24,
                            pushed ? 8 : 48,
                            24,
                            24,
                          ),
                          children: [
                            FadeSlideIn(
                              child: Column(
                                children: [
                                  const BrandMark(size: 96),
                                  const SizedBox(height: 28),
                                  // The prompt in every language, because none is chosen yet.
                                  const Text(
                                    'तुमची भाषा निवडा · अपनी भाषा चुनें · Choose your language',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 32),
                            for (final (i, l) in langs.indexed)
                              FadeSlideIn(
                                index: i + 1,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _LanguageTile(
                                    language: l,
                                    current: pushed && l.code == app.lang,
                                    onTap: () {
                                      if (pushed) nav.pop();
                                      if (l.code != app.lang) {
                                        app.chooseLanguage(l.code);
                                      }
                                    },
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.language,
    required this.onTap,
    this.current = false,
  });

  final Language language;
  final VoidCallback onTap;
  final bool current;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: current ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: current
              ? Palette.marigold
              : Colors.white.withValues(alpha: 0.18),
          width: current ? 1.6 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              language.nativeName.characters.first,
              style: const TextStyle(
                fontFamily: displayFont,
                fontSize: 26,
                color: Colors.white,
                height: 1.2,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  language.nativeName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  language.name,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          current
              ? const Icon(Icons.check_circle_rounded, color: Palette.marigold)
              : const Icon(Icons.arrow_forward_rounded, color: Colors.white70),
        ],
      ),
    ),
  );
}
