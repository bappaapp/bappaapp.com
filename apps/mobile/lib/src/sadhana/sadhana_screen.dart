import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../screens/jap_screen.dart';
import '../sections/sections.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'dhyan_screen.dart';
import 'pranayam_screen.dart';
import 'surya_namaskar_screen.dart';

/// A practice on the sadhana tab: its icon, colours and the page it opens.
class _Practice {
  const _Practice(this.key, this.icon, this.gradient, this.page);

  final String key;
  final IconData icon;
  final Gradient gradient;
  final Widget Function() page;
}

const _night = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF3949AB), Color(0xFF1B2140)],
);

final _practices = [
  _Practice(
    'jap',
    Icons.brightness_7_rounded,
    Gradients.kumkum,
    () => const JapScreen(standalone: true),
  ),
  _Practice(
    'pranayam',
    Icons.air_rounded,
    Gradients.teal,
    () => const PranayamScreen(),
  ),
  _Practice(
    'surya',
    Icons.wb_sunny_rounded,
    Gradients.gold,
    () => const SuryaNamaskarScreen(),
  ),
  _Practice(
    'dhyan',
    Icons.self_improvement_rounded,
    _night,
    () => const DhyanScreen(),
  ),
];

/// The sadhana tab: daily practices (namjap, pranayam, surya namaskar,
/// dhyan) and the creation tools (biodata, invitations, greetings).
class SadhanaScreen extends StatelessWidget {
  const SadhanaScreen({super.key});

  static const createItems = ['biodata', 'invite', 'greeting'];

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: app.t('sadhana.title'),
            subtitle: app.t('sadhana.subtitle'),
            gradient: Gradients.sunrise,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 120),
              children: [
                SectionHeader(app.t('sadhana.practices')),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 1.05,
                  children: [
                    for (final (i, p) in _practices.indexed)
                      FadeSlideIn(
                        index: i,
                        child: _PracticeTile(practice: p),
                      ),
                  ],
                ),
                SectionHeader(app.t('home.create')),
                for (final item in createItems)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: _CreateTile(item: item),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PracticeTile extends StatefulWidget {
  const _PracticeTile({required this.practice});

  final _Practice practice;

  @override
  State<_PracticeTile> createState() => _PracticeTileState();
}

class _PracticeTileState extends State<_PracticeTile> {
  _Practice get practice => widget.practice;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app.jap,
      builder: (context, _) => _tile(context, app),
    );
  }

  Widget _tile(BuildContext context, AppState app) {
    final note = switch (practice.key) {
      'jap' => app.t('jap.today', count: app.jap.today),
      'dhyan' when dhyanMinutesToday(app) > 0 => app.t(
        'dhyan.today',
        count: dhyanMinutesToday(app),
      ),
      _ => app.t('sadhana.${practice.key}.desc'),
    };
    return Pressable(
      key: Key('sadhana-${practice.key}'),
      onTap: () async {
        await Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => practice.page()));
        // Today's jap and dhyan may have grown meanwhile.
        if (mounted) setState(() {});
      },
      child: GradientPanel(
        gradient: practice.gradient,
        radius: BorderRadius.circular(24),
        padding: const EdgeInsets.all(16),
        mandalaSize: 150,
        mandalaOpacity: 0.12,
        mandalaAlignment: const Alignment(2.2, -2.2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
              child: Icon(practice.icon, color: Colors.white),
            ),
            const Spacer(),
            Text(
              app.t('sadhana.${practice.key}'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.25,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateTile extends StatelessWidget {
  const _CreateTile({required this.item});

  final String item;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final desc = app.strings.has('create.$item.desc')
        ? app.t('create.$item.desc')
        : null;
    return Pressable(
      key: Key('sadhana-create-$item'),
      onTap: () => openCreateTool(context, app, item),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: createGradients[item] ?? Gradients.forKey(item),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                createIcons[item] ?? Icons.add_rounded,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.t('create.$item'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (desc != null)
                    Text(
                      desc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
