import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../env.dart';
import '../sections/sections.dart';
import '../stories/stories_row.dart';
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
    // Like manmokale's top bar: the header sits on its own above the list,
    // transparent over the page's canvas, and the list scrolls up to its
    // edge rather than under it.
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _Header(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: app.refresh,
                child: CustomScrollView(
                  slivers: [
                    if (config == null)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: app.error != null
                            ? Center(child: ErrorRetry(onRetry: app.refresh))
                            : const Center(child: CircularProgressIndicator()),
                      )
                    else ...[
                      const SliverToBoxAdapter(child: StoriesRow()),
                      SliverList.list(
                        children: [
                          for (final (i, s) in config.sections.indexed)
                            FadeSlideIn(
                              index: i,
                              child: buildSection(context, s),
                            ),
                        ],
                      ),
                    ],
                    // Room for the floating navigation bar.
                    const SliverToBoxAdapter(child: SizedBox(height: 120)),
                  ],
                ),
              ),
            ),
          ],
        ),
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
    return Container(
      height: 72,
      padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              appName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.primary,
              ),
            ),
          ),
          Tooltip(
            message: app.t('profile.title'),
            child: Pressable(
              key: const Key('profile-button'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
              ),
              child: RingAvatar(
                name: app.user == null
                    ? ''
                    : (app.user!.name.isNotEmpty
                          ? app.user!.name
                          : app.user!.email),
                size: 48,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
