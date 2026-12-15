import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'card_art.dart';
import 'card_editor_screen.dart';

/// Picks what a card is for: greetings or invitations, then the occasion.
class CardOccasionsScreen extends StatefulWidget {
  const CardOccasionsScreen({super.key, this.kind = 'greeting'});

  final String kind;

  @override
  State<CardOccasionsScreen> createState() => _CardOccasionsScreenState();
}

class _CardOccasionsScreenState extends State<CardOccasionsScreen> {
  late String _kind = widget.kind;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final catalog = app.cardCatalog;
    final occasions = catalog?.ofKind(_kind) ?? const <CardOccasion>[];
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: app.t(
              _kind == 'invite' ? 'card.invitations' : 'card.greetings',
            ),
            subtitle: app.t('card.choose_occasion'),
            gradient: _kind == 'invite' ? Gradients.sunrise : Gradients.violet,
            bottom: Row(
              children: [
                for (final k in const ['greeting', 'invite'])
                  Padding(
                    padding: const EdgeInsets.only(left: 16, right: 0),
                    child: ChoiceChip(
                      label: Text(
                        app.t(
                          k == 'invite' ? 'card.invitations' : 'card.greetings',
                        ),
                      ),
                      selected: _kind == k,
                      onSelected: (_) => setState(() => _kind = k),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: catalog == null
                ? Center(child: Text(app.t('create.coming_soon')))
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.9,
                        ),
                    itemCount: occasions.length,
                    itemBuilder: (context, i) => FadeSlideIn(
                      index: i,
                      child: _OccasionTile(
                        occasion: occasions[i],
                        design: catalog.designsFor(occasions[i]).firstOrNull,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                CardEditorScreen(occasion: occasions[i]),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// A tile with the occasion's motif on its first design's colours.
class _OccasionTile extends StatelessWidget {
  const _OccasionTile({
    required this.occasion,
    required this.design,
    required this.onTap,
  });

  final CardOccasion occasion;
  final CardDesign? design;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final d = design;
    final primary = Color(
      d?.color('primary', fallback: 0xFFC2410C) ?? 0xFFC2410C,
    );
    final accent = Color(
      d?.color('accent', fallback: 0xFFF59E0B) ?? 0xFFF59E0B,
    );
    final bg = Color(
      d?.color('background', fallback: 0xFFFFF7E8) ?? 0xFFFFF7E8,
    );
    final ink = Color(d?.color('text', fallback: 0xFF2B1A12) ?? 0xFF2B1A12);
    final motif = switch (occasion.motif) {
      'diya' => Diya(size: 76, body: primary, rim: accent),
      'kalash' => Kalash(size: 80, body: primary, band: accent),
      'mandala' => Rangoli(size: 70, colors: [primary, accent]),
      _ => const SizedBox(height: 76, child: Toran(height: 40)),
    };
    return Pressable(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: accent.withValues(alpha: 0.6), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: primary.withValues(alpha: 0.18),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -40,
              bottom: -40,
              child: Rangoli(
                size: 130,
                colors: [primary, accent],
                opacity: 0.12,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Expanded(child: Center(child: motif)),
                  Text(
                    app.t(occasion.nameKey),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(
                      fontFamily: displayFont,
                      fontSize: 19,
                      height: 1.2,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
