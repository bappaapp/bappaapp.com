import 'package:material_ui/material_ui.dart';

import '../ui/theme.dart';
import 'card_art.dart';
import 'card_sheet.dart';

/// Modern layouts for posting: "aurora" (soft colour glows and a frosted
/// panel), "poster" (big left-aligned type on solid colour) and "photo" (the
/// user's photo under a dark fade). All keep text inside the format's safe
/// area so status and story controls never cover it.
class ModernCard extends StatelessWidget {
  const ModernCard({super.key, required this.sheet});

  final CardSheet sheet;

  @override
  Widget build(BuildContext context) => switch (sheet.design.layout) {
    'poster' => _Poster(sheet),
    'photo' => _Photo(sheet),
    _ => _Aurora(sheet),
  };
}

const _modernTitle = TextStyle(
  fontFamily: uiFont,
  fontWeight: FontWeight.w700,
  height: 1.1,
  letterSpacing: -0.5,
);

/// Shrinks [child] to fit, centred or bottom-aligned, instead of overflowing.
Widget _fit(Widget child, {Alignment alignment = Alignment.center}) =>
    LayoutBuilder(
      builder: (context, c) => Align(
        alignment: alignment,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment,
          child: SizedBox(width: c.maxWidth, child: child),
        ),
      ),
    );

Widget _watermark(CardSheet s, Color color) => s.watermark
    ? Text(
        s.strings.t('biodata.watermark'),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 11, color: color),
      )
    : const SizedBox.shrink();

/// What the card says below the title: the greeting lines, or the invitation
/// details, as a list of rows.
class _Lines {
  _Lines(this.s);

  final CardSheet s;

  String get message => s.value('message');
  String get to => s.value('to_name');
  String get from => s.value('from_name');
  String get hosts => s.value('host_names');
  String get time => s.value('event_time');
  String get venue => s.value('venue');
  String get phone => s.value('contact_phone');
  String get date => s.dateText;
}

// ---------------------------------------------------------------- aurora --

class _Aurora extends StatelessWidget {
  const _Aurora(this.s);

  final CardSheet s;

  @override
  Widget build(BuildContext context) {
    final l = _Lines(s);
    final safe = s.format.safeArea;
    final size = s.size;
    final mix = Color.lerp(s.primary, s.accent, 0.5)!;
    return Stack(
      children: [
        // Soft glows of colour. Radial gradients, not a blur filter: they
        // look the same and cost the GPU nothing, which matters on the web.
        _blob(s.primary, 420, left: -140, top: -120),
        _blob(s.accent, 360, right: -140, top: size.height * 0.32),
        _blob(mix, 380, left: -120, bottom: -140),
        Padding(
          padding: EdgeInsets.fromLTRB(36, 36 + safe.top, 36, 22 + safe.bottom),
          child: Column(
            children: [
              Expanded(
                child: _fit(
                  Column(
                    children: [
                      if (s.headerText.isNotEmpty)
                        _chip(
                          s.headerText,
                          s.ink,
                          Colors.white.withValues(alpha: 0.55),
                        ),
                      const SizedBox(height: 18),
                      s.motif(size: 112),
                      const SizedBox(height: 16),
                      Text(
                        s.titleText,
                        textAlign: TextAlign.center,
                        style: _modernTitle.copyWith(
                          fontSize: 44,
                          color: s.ink,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _panel(l),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _watermark(s, s.ink.withValues(alpha: 0.5)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _blob(
    Color c,
    double d, {
    double? left,
    double? right,
    double? top,
    double? bottom,
  }) {
    // A circle of diameter [d] as if blurred: the glow spreads [spread]
    // beyond its edge and fades out like a gaussian.
    const spread = 130.0;
    return Positioned(
      left: left == null ? null : left - spread,
      right: right == null ? null : right - spread,
      top: top == null ? null : top - spread,
      bottom: bottom == null ? null : bottom - spread,
      child: Container(
        width: d + spread * 2,
        height: d + spread * 2,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              c.withValues(alpha: 0.55),
              c.withValues(alpha: 0.5),
              c.withValues(alpha: 0.22),
              c.withValues(alpha: 0.05),
              c.withValues(alpha: 0),
            ],
            stops: const [0, 0.3, 0.55, 0.8, 1],
          ),
        ),
      ),
    );
  }

  Widget _panel(_Lines l) {
    final muted = s.ink.withValues(alpha: 0.65);
    final rows = <Widget>[
      if (s.occasion.isInvite) ...[
        Text(
          s.strings.t('card.invited'),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: s.primary,
          ),
        ),
        if (l.message.isNotEmpty)
          _gap(Text(l.message, textAlign: TextAlign.center)),
        if (l.date.isNotEmpty)
          _gap(
            Text(
              l.date,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            top: 12,
          ),
        if (l.time.isNotEmpty)
          Text(l.time, style: TextStyle(fontSize: 17, color: muted)),
        if (l.venue.isNotEmpty)
          _gap(_iconLine(Icons.place_rounded, l.venue, s.primary)),
        if (l.hosts.isNotEmpty) ...[
          _gap(
            Text(
              s.strings.t('card.hosts'),
              style: TextStyle(fontSize: 13, color: muted),
            ),
            top: 12,
          ),
          Text(
            l.hosts,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
        ],
        if (l.phone.isNotEmpty)
          _gap(_iconLine(Icons.call_rounded, l.phone, s.primary)),
      ] else ...[
        if (l.to.isNotEmpty)
          Text(
            s.strings.t('card.dear', vars: {'name': l.to}),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
        if (l.message.isNotEmpty)
          _gap(
            Text(
              l.message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, height: 1.5),
            ),
          ),
        if (l.from.isNotEmpty) ...[
          _gap(
            Text(
              s.strings.t('card.with_wishes'),
              style: TextStyle(fontSize: 13, color: muted),
            ),
            top: 14,
          ),
          Text(
            l.from,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
          ),
        ],
      ],
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.85),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: s.primary.withValues(alpha: 0.12),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(children: rows),
    );
  }
}

// ---------------------------------------------------------------- poster --

class _Poster extends StatelessWidget {
  const _Poster(this.s);

  final CardSheet s;

  @override
  Widget build(BuildContext context) {
    final l = _Lines(s);
    final safe = s.format.safeArea;
    final soft = s.ink.withValues(alpha: 0.8);
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [s.primary, s.background],
              ),
            ),
          ),
        ),
        // A giant rangoli cropped by the top-right corner.
        Positioned(
          right: -230,
          top: -210 + safe.top / 2,
          child: Rangoli(size: 600, colors: [s.accent, s.ink], opacity: 0.13),
        ),
        Positioned(
          right: 34,
          top: 40 + safe.top,
          child: s.motif(size: 150, onDark: true),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(38, 40 + safe.top, 38, 26 + safe.bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (s.headerText.isNotEmpty)
                SizedBox(
                  width: 260,
                  child: Text(
                    s.headerText,
                    style: TextStyle(
                      fontSize: 15,
                      color: s.accent,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              const SizedBox(height: 150),
              Expanded(
                child: _fit(
                  alignment: Alignment.bottomLeft,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.titleText,
                        style: _modernTitle.copyWith(
                          fontSize: 56,
                          color: s.ink,
                        ),
                      ),
                      Container(
                        width: 72,
                        height: 6,
                        margin: const EdgeInsets.symmetric(vertical: 18),
                        decoration: BoxDecoration(
                          color: s.accent,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      if (s.occasion.isInvite)
                        ..._invite(l, soft)
                      else
                        ..._greeting(l, soft),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _watermark(s, s.ink.withValues(alpha: 0.5)),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _greeting(_Lines l, Color soft) => [
    if (l.to.isNotEmpty)
      Text(
        s.strings.t('card.dear', vars: {'name': l.to}),
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: s.ink,
        ),
      ),
    if (l.message.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          l.message,
          style: TextStyle(fontSize: 20, height: 1.5, color: soft),
        ),
      ),
    if (l.from.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Text(
          '— ${l.from}',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: s.accent,
          ),
        ),
      ),
  ];

  List<Widget> _invite(_Lines l, Color soft) => [
    Text(
      s.strings.t('card.invited'),
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: s.accent,
      ),
    ),
    if (l.message.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          l.message,
          style: TextStyle(fontSize: 18, height: 1.45, color: soft),
        ),
      ),
    const SizedBox(height: 16),
    if (l.date.isNotEmpty) _row(Icons.event_rounded, l.date, bold: true),
    if (l.time.isNotEmpty) _row(Icons.schedule_rounded, l.time),
    if (l.venue.isNotEmpty) _row(Icons.place_rounded, l.venue),
    if (l.hosts.isNotEmpty) ...[
      const SizedBox(height: 14),
      Text(
        s.strings.t('card.hosts'),
        style: TextStyle(fontSize: 14, color: soft),
      ),
      Text(
        l.hosts,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: s.ink,
        ),
      ),
    ],
    if (l.phone.isNotEmpty) _row(Icons.call_rounded, l.phone),
  ];

  Widget _row(IconData icon, String text, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(icon, size: 20, color: s.accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: bold ? 21 : 18,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: s.ink,
            ),
          ),
        ),
      ],
    ),
  );
}

// ----------------------------------------------------------------- photo --

class _Photo extends StatelessWidget {
  const _Photo(this.s);

  final CardSheet s;

  @override
  Widget build(BuildContext context) {
    final l = _Lines(s);
    final safe = s.format.safeArea;
    final photo = s.photo;
    return Stack(
      children: [
        Positioned.fill(
          child: photo != null
              ? Image.memory(photo, fit: BoxFit.cover, gaplessPlayback: true)
              // Until a photo is added: a warm gradient with the motif.
              : DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [s.primary, Palette.kumkum, s.background],
                    ),
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      // Below the header chip, clear of the title.
                      padding: EdgeInsets.only(top: safe.top + 72),
                      child: s.motif(size: 150, onDark: true),
                    ),
                  ),
                ),
        ),
        // Fades so white text reads on any photo.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.2, 0.42, 1],
                colors: [
                  Colors.black.withValues(alpha: 0.45),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.88),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(32, 28 + safe.top, 32, 22 + safe.bottom),
          child: Column(
            children: [
              if (s.headerText.isNotEmpty)
                _chip(
                  s.headerText,
                  Colors.white,
                  Colors.black.withValues(alpha: 0.3),
                ),
              Expanded(
                child: _fit(
                  alignment: Alignment.bottomLeft,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.titleText,
                        style: _modernTitle.copyWith(
                          fontSize: 46,
                          color: Colors.white,
                          shadows: const [
                            Shadow(blurRadius: 12, color: Colors.black54),
                          ],
                        ),
                      ),
                      Container(
                        width: 64,
                        height: 5,
                        margin: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: s.primary,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      if (s.occasion.isInvite)
                        ..._invite(l)
                      else
                        ..._greeting(l),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _watermark(s, Colors.white60),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _greeting(_Lines l) => [
    if (l.to.isNotEmpty)
      Text(
        s.strings.t('card.dear', vars: {'name': l.to}),
        style: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    if (l.message.isNotEmpty)
      Text(
        l.message,
        style: const TextStyle(fontSize: 19, height: 1.45, color: Colors.white),
      ),
    if (l.from.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Text(
          '— ${l.from}',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            color: s.accent,
          ),
        ),
      ),
  ];

  List<Widget> _invite(_Lines l) => [
    Text(
      s.strings.t('card.invited'),
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: s.accent,
      ),
    ),
    if (l.message.isNotEmpty)
      Text(
        l.message,
        style: const TextStyle(fontSize: 17, height: 1.45, color: Colors.white),
      ),
    const SizedBox(height: 12),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (l.date.isNotEmpty) _pill(Icons.event_rounded, l.date),
        if (l.time.isNotEmpty) _pill(Icons.schedule_rounded, l.time),
        if (l.venue.isNotEmpty) _pill(Icons.place_rounded, l.venue),
      ],
    ),
    if (l.hosts.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Text(
          l.hosts,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    if (l.phone.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: _pill(Icons.call_rounded, l.phone),
      ),
  ];

  Widget _pill(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: s.accent),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

// --------------------------------------------------------------- helpers --

Widget _chip(String text, Color fg, Color bg) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
  child: Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(fontFamily: displayFont, fontSize: 15, color: fg),
  ),
);

Widget _gap(Widget child, {double top = 6}) => Padding(
  padding: EdgeInsets.only(top: top),
  child: child,
);

Widget _iconLine(IconData icon, String text, Color color) => Row(
  mainAxisAlignment: MainAxisAlignment.center,
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Icon(icon, size: 18, color: color),
    ),
    const SizedBox(width: 6),
    Flexible(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 17),
      ),
    ),
  ],
);
