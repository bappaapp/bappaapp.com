import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../sections/sections.dart';
import '../ui/widgets.dart';
import 'async_view.dart';

/// The home screen: the app's name, then the sections the server chose (CFG-7).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final config = app.config;
    return Scaffold(
      body: Stack(
        children: [
          // A soft peach glow behind the header, fading into the sand.
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 380,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFDCC6), Color(0x00FAF0E6)],
                ),
              ),
            ),
          ),
          RefreshIndicator(
            onRefresh: app.refresh,
            edgeOffset: MediaQuery.paddingOf(context).top,
            child: CustomScrollView(
              slivers: [
                const SliverToBoxAdapter(child: _Header()),
                if (config == null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: app.error != null
                        ? Center(child: ErrorRetry(onRetry: app.refresh))
                        : const Center(child: CircularProgressIndicator()),
                  )
                else
                  SliverList.list(
                    children: [
                      for (final (i, s) in config.sections.indexed)
                        FadeSlideIn(index: i, child: buildSection(context, s)),
                    ],
                  ),
                // Room for the floating navigation bar.
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The app's name, large, with the language switcher.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final top = MediaQuery.paddingOf(context).top;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, top + 12, 12, 4),
      child: Row(
        children: [
          const BrandMark(size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              app.t('app.name'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.primary,
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: '',
            onSelected: app.chooseLanguage,
            itemBuilder: (_) => [
              for (final l in app.config?.languages ?? const [])
                CheckedPopupMenuItem(
                  value: l.code,
                  checked: l.code == app.lang,
                  child: Text(l.nativeName),
                ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.translate, size: 18, color: scheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    (app.lang ?? '').toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
