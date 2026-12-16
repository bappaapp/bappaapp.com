import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../env.dart';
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
