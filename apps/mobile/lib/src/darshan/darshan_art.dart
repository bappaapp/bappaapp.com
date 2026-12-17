import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/art.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'deity_art.dart';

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
/// otherwise the deity painted ([DeityArt]), or their sacred symbol in gold. Painted, never blurred,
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
            child: () {
              final drawn = DeityArt.has(deity.key)
                  ? DeityArt(
                      deityKey: deity.key,
                      size: inner,
                      accent: deity.accent,
                    )
                  : symbol;
              final url = deity.imageUrl;
              return url == null
                  ? drawn
                  : ArtImage(
                      faceOf(url),
                      width: inner,
                      height: inner,
                      fit: BoxFit.cover,
                      fallback: drawn,
                    );
            }(),
          ),
        ],
      ),
    );
  }
}
