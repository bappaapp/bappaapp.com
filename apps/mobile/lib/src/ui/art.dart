import 'package:material_ui/material_ui.dart';

/// The head-and-shoulders crop of a library picture, for circles: the
/// server keeps `<name>-face.webp` beside each `<name>.webp` under /art/
/// (scripts/build_art.py). Any other URL is used as it is.
String faceOf(String url) {
  if (!url.contains('/art/') || !url.endsWith('.webp')) return url;
  if (url.endsWith('-face.webp')) return url;
  return '${url.substring(0, url.length - 5)}-face.webp';
}

/// A picture from the network that fades in, and shows [fallback] while it
/// loads and if it cannot.
class ArtImage extends StatelessWidget {
  const ArtImage(
    this.url, {
    super.key,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.fallback = const SizedBox.shrink(),
    this.width,
    this.height,
  });

  final String url;
  final BoxFit fit;
  final Alignment alignment;
  final Widget fallback;
  final double? width, height;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: fit,
      alignment: alignment,
      width: width,
      height: height,
      gaplessPlayback: true,
      // Scenes are stretched to fill a 9:16 story; bicubic keeps them
      // smooth there and in the shared image.
      filterQuality: FilterQuality.high,
      frameBuilder: (context, child, frame, sync) {
        if (sync) return child;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            if (frame == null) Positioned.fill(child: fallback),
            AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 300),
              child: child,
            ),
          ],
        );
      },
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

/// A scene plate filling the space behind a story, darkened towards the
/// bottom so white text on it stays readable.
class SceneBackdrop extends StatelessWidget {
  const SceneBackdrop({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ArtImage(url, fit: BoxFit.cover),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x66000000), Color(0x33000000), Color(0xE6000000)],
              stops: [0, 0.35, 0.8],
            ),
          ),
        ),
      ],
    );
  }
}

/// A full-figure cut-out standing in a soft glow of [glow].
class ArtFigure extends StatelessWidget {
  const ArtFigure({
    super.key,
    required this.url,
    required this.height,
    this.glow = const Color(0xFFFFC94A),
    this.fallback = const SizedBox.shrink(),
  });

  final String url;
  final double height;
  final Color glow;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: height * 0.02,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    glow.withValues(alpha: 0.55),
                    glow.withValues(alpha: 0.15),
                    glow.withValues(alpha: 0),
                  ],
                  stops: const [0.2, 0.55, 1],
                ),
              ),
              child: SizedBox.square(dimension: height * 0.75),
            ),
          ),
          ArtImage(url, height: height, fallback: fallback),
        ],
      ),
    );
  }
}
