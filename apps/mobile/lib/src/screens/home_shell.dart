import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../library/library_screen.dart';
import 'home_screen.dart';
import '../sadhana/sadhana_screen.dart';

/// Bottom navigation, floating over the content.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tabs = <(NavigationDestination, Widget)>[
      (
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home_rounded),
          label: app.t('nav.home'),
        ),
        const HomeScreen(),
      ),
      (
        NavigationDestination(
          icon: const Icon(Icons.auto_stories_outlined),
          selectedIcon: const Icon(Icons.auto_stories),
          label: app.t('nav.library'),
        ),
        const LibraryScreen(),
      ),
      (
        NavigationDestination(
          icon: const Icon(Icons.self_improvement_outlined),
          selectedIcon: const Icon(Icons.self_improvement),
          label: app.t('nav.sadhana'),
        ),
        const SadhanaScreen(),
      ),
    ];
    return ValueListenableBuilder<int>(
      valueListenable: app.tab,
      builder: (context, index, _) {
        final i = index.clamp(0, tabs.length - 1);
        return Scaffold(
          extendBody: true,
          // Rebuild screens when the language changes so they reload content.
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(
              key: ValueKey('${app.lang}-$i'),
              child: tabs[i].$2,
            ),
          ),
          bottomNavigationBar: _FloatingNav(
            selected: i,
            onSelected: (v) => app.tab.value = v,
            destinations: [for (final t in tabs) t.$1],
          ),
        );
      },
    );
  }
}

class _FloatingNav extends StatelessWidget {
  const _FloatingNav({
    required this.selected,
    required this.onSelected,
    required this.destinations,
  });

  final int selected;
  final ValueChanged<int> onSelected;
  final List<NavigationDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          // Nearly opaque instead of a live backdrop blur, which redrew on
          // every scroll frame and could exhaust the GPU in the browser.
          child: ColoredBox(
            color: scheme.surfaceContainerLow.withValues(alpha: 0.96),
            child: NavigationBar(
              selectedIndex: selected,
              onDestinationSelected: onSelected,
              destinations: destinations,
            ),
          ),
        ),
      ),
    );
  }
}
