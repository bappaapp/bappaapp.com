import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../screens/content_detail_screen.dart';
import '../ui/dates.dart';
import '../ui/share.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'darshan_art.dart';

/// The home screen's darshan card: the deity of the day in their colours.
/// Opens [DarshanScreen].
class DarshanSection extends StatelessWidget {
  const DarshanSection({super.key, required this.config});
  final SectionConfig config;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => app.ensureDarshanFresh(),
    );
    final darshan = app.darshan;
    final title = app.t(config.str('title_key') ?? 'home.title');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: darshan == null
            // Until the first darshan arrives: the title on the brand colours.
            ? GradientPanel(
                key: const ValueKey('darshan-loading'),
                gradient: Gradients.sunrise,
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontFamily: displayFont,
                          fontSize: 30,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const Icon(Icons.temple_hindu, size: 64),
                  ],
                ),
              )
            : _card(context, app, darshan, title),
      ),
    );
  }

  Widget _card(
    BuildContext context,
    AppState app,
    Darshan darshan,
    String title,
  ) {
    final d = darshan.deity;
    final date = DateTime.tryParse(darshan.date);
    return Pressable(
      key: ValueKey('darshan-${darshan.date}-${d.key}'),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DarshanScreen(darshan: darshan)),
      ),
      child: GradientPanel(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(d.background, d.primary, 0.55)!, d.background],
        ),
        mandalaSize: 0,
        padding: const EdgeInsets.fromLTRB(22, 20, 12, 20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: d.accent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      darshan.festival != null
                          ? app.t('festival.${darshan.festival}')
                          : title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: d.accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    app.t(d.nameKey),
                    style: const TextStyle(
                      fontFamily: displayFont,
                      fontSize: 32,
                      height: 1.15,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    d.mantra.split('\n').first,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: displayFont,
                      fontSize: 17,
                      color: d.accent,
                    ),
                  ),
                  if (date != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      longDate(app.strings, date, year: false),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Hero(
              tag: 'darshan-halo',
              child: DarshanHalo(deity: d, size: 128),
            ),
          ],
        ),
      ),
    );
  }
}

/// The day's darshan in full: the deity, the mantra and its meaning, the
/// aarti, and sharing as a status image.
class DarshanScreen extends StatelessWidget {
  const DarshanScreen({super.key, required this.darshan});

  final Darshan darshan;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final d = darshan.deity;
    final date = DateTime.tryParse(darshan.date);
    final aarti = d.aarti;
    return Scaffold(
      backgroundColor: d.background,
      appBar: AppBar(
        foregroundColor: Colors.white,
        title: Text(app.t('home.title')),
        titleTextStyle: const TextStyle(
          fontFamily: displayFont,
          fontSize: 22,
          color: Colors.white,
        ),
      ),
      extendBodyBehindAppBar: true,
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: d.gradient),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            children: [
              Center(
                child: Hero(
                  tag: 'darshan-halo',
                  child: DarshanHalo(deity: d, size: 260),
                ),
              ),
              if (darshan.festival != null)
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 4, bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: d.accent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      app.t('festival.${darshan.festival}'),
                      style: TextStyle(
                        color: d.background,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              Text(
                app.t(d.nameKey),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: displayFont,
                  fontSize: 40,
                  height: 1.2,
                  color: Colors.white,
                ),
              ),
              if (date != null)
                Text(
                  longDate(app.strings, date),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: d.accent.withValues(alpha: 0.4)),
                ),
                child: Column(
                  children: [
                    Text(
                      app.t('darshan.mantra'),
                      style: TextStyle(
                        color: d.accent,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      d.mantra,
                      key: const Key('darshan-mantra'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: displayFont,
                        fontSize: d.mantra.length > 40 ? 22 : 28,
                        height: 1.5,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Divider(color: d.accent.withValues(alpha: 0.3)),
                    const SizedBox(height: 6),
                    Text(
                      app.t('darshan.meaning'),
                      style: TextStyle(
                        color: d.accent,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      app.t(d.meaningKey),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                key: const Key('darshan-share'),
                style: FilledButton.styleFrom(
                  backgroundColor: d.accent,
                  foregroundColor: d.background,
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    fullscreenDialog: true,
                    builder: (_) => _DarshanShareScreen(darshan: darshan),
                  ),
                ),
                icon: const Icon(Icons.share_rounded),
                label: Text(app.t('darshan.share')),
              ),
              if (aarti != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('darshan-aarti'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: d.accent.withValues(alpha: 0.6)),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ContentDetailScreen(slug: aarti),
                    ),
                  ),
                  icon: const Icon(Icons.music_note_rounded),
                  label: Text(app.t('darshan.read_aarti')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows the 9:16 status image, then shares it.
class _DarshanShareScreen extends StatefulWidget {
  const _DarshanShareScreen({required this.darshan});

  final Darshan darshan;

  @override
  State<_DarshanShareScreen> createState() => _DarshanShareScreenState();
}

class _DarshanShareScreenState extends State<_DarshanShareScreen> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    final app = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final png = await capturePng(_key, pixelRatio: 2);
      if (!mounted) return;
      await sharePng(
        context,
        png,
        name: fileBase('darshan', app.t(widget.darshan.deity.nameKey)),
        text: '${app.t('home.title')}: ${app.t(widget.darshan.deity.nameKey)}',
      );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(app.t('common.error'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('darshan.share'))),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: FilledButton.icon(
            key: const Key('darshan-share-now'),
            onPressed: _busy ? null : _share,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.share_rounded),
            label: Text(app.t('card.share')),
          ),
        ),
      ),
      body: Container(
        color: scheme.surfaceContainer,
        padding: const EdgeInsets.all(20),
        alignment: Alignment.center,
        child: FittedBox(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              boxShadow: [BoxShadow(blurRadius: 18, color: Color(0x40000000))],
            ),
            child: RepaintBoundary(
              key: _key,
              child: DarshanStatusCard(
                darshan: widget.darshan,
                strings: app.strings,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
