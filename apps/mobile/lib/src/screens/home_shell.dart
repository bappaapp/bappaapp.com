import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import 'aarti_list_screen.dart';
import 'home_screen.dart';
import 'jap_screen.dart';
import 'mandal_list_screen.dart';

/// Bottom navigation. The mandal tab shows only when its feature flag is on (CFG-9).
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final showMandal = app.config?.flag('mandal') ?? false;
    final tabs = <(NavigationDestination, Widget)>[
      (
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home),
          label: app.t('nav.home'),
        ),
        const HomeScreen(),
      ),
      (
        NavigationDestination(
          icon: const Icon(Icons.library_music_outlined),
          selectedIcon: const Icon(Icons.library_music),
          label: app.t('nav.aarti'),
        ),
        const AartiListScreen(),
      ),
      (
        NavigationDestination(
          icon: const Icon(Icons.self_improvement_outlined),
          selectedIcon: const Icon(Icons.self_improvement),
          label: app.t('nav.jap'),
        ),
        const JapScreen(),
      ),
      if (showMandal)
        (
          NavigationDestination(
            icon: const Icon(Icons.groups_outlined),
            selectedIcon: const Icon(Icons.groups),
            label: app.t('nav.mandal'),
          ),
          const MandalListScreen(),
        ),
    ];
    return ValueListenableBuilder<int>(
      valueListenable: app.tab,
      builder: (context, index, _) {
        final i = index.clamp(0, tabs.length - 1);
        return Scaffold(
          // Rebuild screens when the language changes so they reload content.
          body: KeyedSubtree(
            key: ValueKey('${app.lang}-$i'),
            child: tabs[i].$2,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: i,
            onDestinationSelected: (v) => app.tab.value = v,
            destinations: [for (final t in tabs) t.$1],
          ),
        );
      },
    );
  }
}
