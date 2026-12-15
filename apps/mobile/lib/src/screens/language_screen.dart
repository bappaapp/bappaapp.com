import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import 'async_view.dart';

/// First-launch language picker (FR-3.1). Shows each language in its own script.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: AsyncView<List<Language>>(
          load: app.api.languages,
          builder: (context, langs) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 24),
              const Icon(Icons.temple_hindu, size: 64),
              const SizedBox(height: 16),
              // The prompt in every language, because none is chosen yet.
              Text(
                'तुमची भाषा निवडा · अपनी भाषा चुनें · Choose your language',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 24),
              for (final l in langs)
                Card(
                  child: ListTile(
                    title: Text(
                      l.nativeName,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    subtitle: Text(l.name),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => app.chooseLanguage(l.code),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
