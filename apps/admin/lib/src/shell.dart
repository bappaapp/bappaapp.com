import 'package:material_ui/material_ui.dart';

import 'admin_app.dart';
import 'config_page.dart';
import 'content_page.dart';
import 'strings_page.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final session = AdminScope.of(context);
    final user = session.user!;
    final pages = <(NavigationRailDestination, Widget)>[
      (
        const NavigationRailDestination(
          icon: Icon(Icons.translate),
          label: Text('Strings'),
        ),
        const StringsPage(),
      ),
      (
        const NavigationRailDestination(
          icon: Icon(Icons.library_music),
          label: Text('Content'),
        ),
        const ContentPage(),
      ),
      if (user.hasRole('editor'))
        (
          const NavigationRailDestination(
            icon: Icon(Icons.tune),
            label: Text('Config'),
          ),
          const ConfigPage(),
        ),
    ];
    final i = _index.clamp(0, pages.length - 1);
    return Scaffold(
      appBar: AppBar(
        title: const Text('BappaApp Admin'),
        actions: [
          Center(child: Text('${user.phone}  ·  ${user.roles.join(', ')}')),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: session.signOut,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: i,
            labelType: NavigationRailLabelType.all,
            onDestinationSelected: (v) => setState(() => _index = v),
            destinations: [for (final p in pages) p.$1],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: pages[i].$2),
        ],
      ),
    );
  }
}
