import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../sections/sections.dart';
import '../ui/widgets.dart';
import 'async_view.dart';
import 'profile_screen.dart';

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

/// The app's name, large, with the profile button.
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
          IconButton.filledTonal(
            tooltip: app.t('profile.title'),
            iconSize: 28,
            icon: const Icon(Icons.person_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
