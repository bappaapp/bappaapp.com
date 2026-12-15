import 'dart:math' as math;

import 'package:bappa_core/bappa_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/theme.dart';
import 'card_art.dart';
import 'card_modern.dart';

/// Where a card will be posted. Sizes are logical; cards are captured at 2×.
enum CardFormat {
  /// Instagram feed and WhatsApp chats: 1080 × 1350.
  post(Size(540, 675), 'card.format.post'),

  /// WhatsApp status and Instagram stories: 1080 × 1920. The apps draw their
  /// own controls over the top and bottom, so text keeps clear of those strips.
  status(Size(540, 960), 'card.format.status');

  const CardFormat(this.size, this.labelKey);

  final Size size;
  final String labelKey;

  /// Space at the top and bottom that the posting app may cover.
  EdgeInsets get safeArea => this == status
      ? const EdgeInsets.only(top: 110, bottom: 140)
      : EdgeInsets.zero;
}

/// Layouts drawn by [ModernCard]; the rest are traditional.
const modernLayouts = {'aurora', 'poster', 'photo'};

/// A greeting or invitation card in one of the designs from config.
class CardSheet extends StatelessWidget {
  const CardSheet({
    super.key,
    required this.occasion,
    required this.design,
    required this.data,
    required this.strings,
    this.format = CardFormat.post,
    this.photo,
    this.watermark = true,
  });

  final CardOccasion occasion;
  final CardDesign design;
  final Map<String, Object?> data;
  final Strings strings;
  final CardFormat format;

  /// The user's photo, for the `photo` layout.
  final Uint8List? photo;
  final bool watermark;

  Size get size => format.size;

  Color _c(String name, int fallback) =>
      Color(design.color(name, fallback: fallback));
  Color get primary => _c('primary', 0xFFC2410C);
  Color get accent => _c('accent', 0xFFF59E0B);
  Color get background => _c('background', 0xFFFFF7E8);
  Color get ink => _c('text', 0xFF2B1A12);

  /// Titles and icons: the primary colour, or the accent on dark designs.
  Color get highlight => design.layout == 'night' ? accent : primary;

  String _s(String id) => '${data[id] ?? ''}'.trim();

  /// A form value as text, trimmed.
  String value(String id) => _s(id);

  /// The line at the top, such as "॥ श्री गणेशाय नमः ॥".
  String get headerText =>
      occasion.headerKey == null ? '' : strings.t(occasion.headerKey!);

  String get titleText => strings.t(occasion.titleKey);

  /// The event date in words when month names are available, such as
  /// "रविवार, 24 जानेवारी 2027", else 24-01-2027.
  String get dateText {
    final iso = _s('event_date');
    if (iso.isEmpty) return '';
    final d = DateTime.tryParse(iso);
    if (d == null) return iso;
    if (!strings.has('month.1') || !strings.has('weekday.1')) {
      return FormFieldDef.formatDate(d);
    }
    return '${strings.t('weekday.${d.weekday}')}, ${d.day} '
        '${strings.t('month.${d.month}')} ${d.year}';
  }

  /// The centre motif for this occasion; [onDark] picks colours that show on
  /// a dark background.
  Widget motif({double size = 132, bool onDark = false}) =>
      _motif(onDark, size: size);

  @override
  Widget build(BuildContext context) {
    final night = design.layout == 'night';
    if (modernLayouts.contains(design.layout)) {
      return SizedBox.fromSize(
        size: size,
        child: Material(
          color: background,
          clipBehavior: Clip.hardEdge,
          child: DefaultTextStyle(
            style: TextStyle(
              fontFamily: uiFont,
              color: ink,
              fontSize: 17,
              height: 1.4,
            ),
            child: ModernCard(sheet: this),
          ),
        ),
      );
    }
    final safe = format.safeArea;
    return SizedBox.fromSize(
      size: size,
      child: Material(
        color: background,
        // Corner rangolis hang over the edge; keep them inside the card.
        clipBehavior: Clip.hardEdge,
        child: DefaultTextStyle(
          style: TextStyle(
            fontFamily: uiFont,
            color: ink,
            fontSize: 17,
            height: 1.4,
          ),
          child: Stack(
            children: [
              ...switch (design.layout) {
                'night' => _nightBackdrop(),
                'rangoli' => _rangoliBackdrop(),
                _ => _festiveBackdrop(),
              },
              if (occasion.motif == 'toran')
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Toran(height: 72),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  44,
                  (occasion.motif == 'toran' ? 84 : 44) + safe.top,
                  44,
                  (watermark ? 44 : 40) + safe.bottom,
                ),
                child: _content(night),
              ),
              if (watermark)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 26 + safe.bottom,
                  child: Text(
                    strings.t('biodata.watermark'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: ink.withValues(alpha: 0.45),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _festiveBackdrop() => [
    Positioned.fill(
      child: Container(
        margin: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: primary, width: 3),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Container(
          margin: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            border: Border.all(color: accent, width: 1.2),
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
    ),
    for (final a in [Alignment.bottomLeft, Alignment.bottomRight])
      Align(
        alignment: a,
        child: Transform.translate(
          offset: Offset(a.x * 60, 60),
          child: Rangoli(size: 180, colors: [accent, primary], opacity: 0.18),
        ),
      ),
  ];

  List<Widget> _nightBackdrop() {
    final rnd = math.Random(occasion.key.hashCode);
    return [
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [primary, background],
            ),
          ),
        ),
      ),
      // Stars, placed the same way every time for an occasion.
      for (var i = 0; i < 40; i++)
        Positioned(
          left: rnd.nextDouble() * size.width,
          top: rnd.nextDouble() * size.height * 0.6,
          child: Container(
            width: 2 + rnd.nextDouble() * 2.5,
            height: 2 + rnd.nextDouble() * 2.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.3 + rnd.nextDouble() * 0.5),
            ),
          ),
        ),
      // A row of small diyas along the bottom.
      Positioned(
        left: 0,
        right: 0,
        bottom: 44,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (var i = 0; i < 5; i++)
              Opacity(
                opacity: 0.55,
                child: Diya(size: 44, body: accent, rim: accent),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _rangoliBackdrop() => [
    Positioned(
      top: -150,
      left: (size.width - 460) / 2,
      child: Rangoli(
        size: 460,
        colors: [primary, accent, primary.withValues(alpha: 0.6)],
        opacity: 0.11,
      ),
    ),
    Positioned(
      bottom: -110,
      right: -110,
      child: Rangoli(size: 260, colors: [accent, primary], opacity: 0.22),
    ),
    Positioned(
      bottom: -90,
      left: -90,
      child: Rangoli(size: 200, colors: [primary, accent], opacity: 0.18),
    ),
  ];

  Widget _motif(bool night, {double size = 132}) {
    final s = size;
    return switch (occasion.motif) {
      'diya' => Diya(size: s, body: primary, rim: accent),
      'kalash' => Kalash(
        size: s,
        body: night ? accent : primary,
        band: night ? primary : accent,
      ),
      'mandala' => Rangoli(
        size: s * 0.9,
        // Dark designs use the bright colours, or the petals vanish.
        colors: night
            ? [accent, Color.lerp(accent, Colors.white, 0.45)!, accent]
            : [primary, accent, Color.lerp(primary, accent, 0.5)!],
      ),
      // With a toran across the top, the centre holds a glowing Om.
      _ => Container(
        width: s * 0.79,
        height: s * 0.79,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [accent, primary]),
          boxShadow: [
            BoxShadow(color: accent.withValues(alpha: 0.5), blurRadius: 30),
          ],
        ),
        child: Text(
          'ॐ',
          style: TextStyle(
            fontFamily: displayFont,
            fontSize: s * 0.44,
            color: Colors.white,
            height: 1.2,
          ),
        ),
      ),
    };
  }

  Widget _content(bool night) {
    final header = occasion.headerKey == null
        ? ''
        : strings.t(occasion.headerKey!);
    final titleColor = highlight;
    final message = _s('message');
    return LayoutBuilder(
      // Long text scales down instead of overflowing the card.
      builder: (context, c) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          // Centred, so a short message does not leave an empty bottom half.
          alignment: Alignment.center,
          child: SizedBox(
            width: c.maxWidth,
            child: Column(
              children: [
                if (header.isNotEmpty)
                  Text(
                    header,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: displayFont,
                      fontSize: 18,
                      color: titleColor,
                    ),
                  ),
                const SizedBox(height: 10),
                _motif(night),
                const SizedBox(height: 14),
                Text(
                  strings.t(occasion.titleKey),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: displayFont,
                    fontSize: 36,
                    height: 1.25,
                    color: titleColor,
                  ),
                ),
                _divider(),
                if (occasion.isInvite)
                  ..._invite(message)
                else
                  ..._greeting(message),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _divider() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(width: 60, height: 1.5, color: accent),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Transform.rotate(
            angle: math.pi / 4,
            child: Container(width: 8, height: 8, color: accent),
          ),
        ),
        Container(width: 60, height: 1.5, color: accent),
      ],
    ),
  );

  List<Widget> _greeting(String message) {
    final to = _s('to_name');
    final from = _s('from_name');
    return [
      if (to.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            strings.t('card.dear', vars: {'name': to}),
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
          ),
        ),
      if (message.isNotEmpty)
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 19, height: 1.5),
        ),
      if (from.isNotEmpty) ...[
        const SizedBox(height: 18),
        Text(
          strings.t('card.with_wishes'),
          style: TextStyle(fontSize: 14, color: ink.withValues(alpha: 0.7)),
        ),
        Text(
          from,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ],
    ];
  }

  List<Widget> _invite(String message) {
    final date = _s('event_date');
    final time = _s('event_time');
    final when = [
      if (date.isNotEmpty) dateText,
      if (time.isNotEmpty) time,
    ].join(' · ');
    final venue = _s('venue');
    final hosts = _s('host_names');
    final phone = _s('contact_phone');
    return [
      Text(
        strings.t('card.invited'),
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
      if (message.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17),
          ),
        ),
      const SizedBox(height: 14),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.6)),
        ),
        child: Column(
          children: [
            if (when.isNotEmpty) _detail(Icons.event_rounded, when, bold: true),
            if (venue.isNotEmpty) _detail(Icons.place_rounded, venue),
          ],
        ),
      ),
      if (hosts.isNotEmpty) ...[
        const SizedBox(height: 14),
        Text(
          strings.t('card.hosts'),
          style: TextStyle(fontSize: 14, color: ink.withValues(alpha: 0.7)),
        ),
        Text(
          hosts,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
        ),
      ],
      if (phone.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: _detail(Icons.call_rounded, phone),
        ),
    ];
  }

  Widget _detail(IconData icon, String text, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(icon, size: 18, color: highlight),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ],
    ),
  );
}
