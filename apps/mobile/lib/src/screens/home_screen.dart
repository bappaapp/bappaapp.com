import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../sections/sections.dart';
import 'async_view.dart';

/// The home screen is a list of sections chosen by the server (CFG-7).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final config = app.config;
    return Scaffold(
      appBar: AppBar(
        title: Text(app.t('app.name')),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.translate),
            onSelected: app.chooseLanguage,
            itemBuilder: (_) => [
              for (final l in config?.languages ?? const [])
                CheckedPopupMenuItem(
                  value: l.code,
                  checked: l.code == app.lang,
                  child: Text(l.nativeName),
                ),
            ],
          ),
        ],
      ),
      body: config == null
          ? (app.error != null
                ? Center(child: ErrorRetry(onRetry: app.refresh))
                : const Center(child: CircularProgressIndicator()))
          : RefreshIndicator(
              onRefresh: app.refresh,
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  for (final s in config.sections) buildSection(context, s),
                ],
              ),
            ),
    );
  }
}
