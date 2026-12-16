import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../cards/card_sheet.dart' show CardFormat;
import '../ui/dates.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// The deity's colours, read from the darshan config.
extension DarshanColors on DarshanDeity {
  Color get primary => Color(color('primary'));
  Color get accent => Color(color('accent', fallback: 0xFFFFC94A));
  Color get background => Color(color('background', fallback: 0xFF2A1D17));

  /// Deep background into the deity's colour, for full-bleed surfaces.
  LinearGradient get gradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color.lerp(background, primary, 0.35)!, background],
  );
}

/// The deity in a glowing halo: a licensed photo when the config has one,
/// otherwise the deity's sacred symbol drawn in gold. Painted, never blurred,
/// so it is cheap on the web too.
class DarshanHalo extends StatelessWidget {
  const DarshanHalo({super.key, required this.deity, this.size = 200});

  final DarshanDeity deity;
  final double size;

  @override
  Widget build(BuildContext context) {
    final inner = size * 0.62;
    final symbol = Text(
      deity.symbol,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: displayFont,
        fontSize: inner * (deity.symbol.characters.length > 2 ? 0.3 : 0.48),
        height: 1.15,
        color: deity.accent,
        // A dark edge keeps the strokes crisp; a faint, tight halo gives the
        // glow. A wide halo in the text's own colour smudged the letters.
        shadows: [
          Shadow(
            color: Colors.black.withValues(alpha: 0.45),
            offset: Offset(0, size * 0.004),
            blurRadius: size * 0.008,
          ),
          Shadow(
            color: deity.accent.withValues(alpha: 0.35),
            blurRadius: size * 0.03,
          ),
        ],
      ),
    );
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Light spreading from the deity.
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  deity.accent.withValues(alpha: 0.55),
                  deity.accent.withValues(alpha: 0.18),
                  deity.accent.withValues(alpha: 0),
                ],
                stops: const [0.3, 0.62, 1],
              ),
            ),
            child: SizedBox.square(dimension: size),
          ),
          Mandala(size: size * 0.92, color: deity.accent, opacity: 0.35),
          Container(
            width: inner,
            height: inner,
            alignment: Alignment.center,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Color.lerp(deity.primary, Colors.white, 0.1)!,
                  deity.background,
                ],
              ),
              border: Border.all(color: deity.accent, width: size * 0.012),
            ),
            child: deity.imageUrl == null
                ? symbol
                : Image.network(
                    deity.imageUrl!,
                    width: inner,
                    height: inner,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => symbol,
                  ),
          ),
        ],
      ),
    );
  }
}

/// Today's darshan as a 9:16 image for WhatsApp status and Instagram
/// stories, with text kept out of the bands those apps cover.
class DarshanStatusCard extends StatelessWidget {
  const DarshanStatusCard({
    super.key,
    required this.darshan,
    required this.strings,
  });

  final Darshan darshan;
  final Strings strings;

  static Size get size => CardFormat.status.size;

  @override
  Widget build(BuildContext context) {
    final d = darshan.deity;
    final safe = CardFormat.status.safeArea;
    final date = DateTime.tryParse(darshan.date);
    final festival = darshan.festival;
    return SizedBox.fromSize(
      size: size,
      child: Material(
        clipBehavior: Clip.hardEdge,
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: d.gradient),
          child: DefaultTextStyle(
            style: const TextStyle(fontFamily: uiFont, color: Colors.white),
            textAlign: TextAlign.center,
            child: Padding(
              padding: EdgeInsets.fromLTRB(36, safe.top, 36, safe.bottom - 40),
              child: Column(
                children: [
                  Text(
                    strings.t('home.title'),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                      color: d.accent,
                    ),
                  ),
                  if (date != null)
                    Text(
                      longDate(strings, date),
                      style: const TextStyle(
                        fontSize: 17,
                        color: Colors.white70,
                      ),
                    ),
                  if (festival != null) ...[
                    const SizedBox(height: 10),
                    _pill(strings.t('festival.$festival'), d),
                  ],
                  const Spacer(),
                  DarshanHalo(deity: d, size: 330),
                  const SizedBox(height: 8),
                  Text(
                    strings.t(d.nameKey),
                    style: const TextStyle(
                      fontFamily: displayFont,
                      fontSize: 52,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: d.accent.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          d.mantra,
                          style: TextStyle(
                            fontFamily: displayFont,
                            fontSize: d.mantra.length > 40 ? 24 : 32,
                            height: 1.45,
                            color: d.accent,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          strings.t(d.meaningKey),
                          style: const TextStyle(
                            fontSize: 17,
                            height: 1.45,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const BrandMark(size: 30, glow: false),
                      const SizedBox(width: 10),
                      Text(
                        strings.t('biodata.watermark'),
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _pill(String text, DarshanDeity d) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
  decoration: BoxDecoration(
    color: d.accent,
    borderRadius: BorderRadius.circular(20),
  ),
  child: Text(
    text,
    style: TextStyle(
      color: d.background,
      fontWeight: FontWeight.w700,
      fontSize: 15,
    ),
  ),
);
