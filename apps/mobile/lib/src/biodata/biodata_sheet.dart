import 'dart:typed_data';

import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/widgets.dart';

/// A biodata drawn on an A4 page (595 × 842 points). Layout and colours come
/// from the design in config; labels are in the biodata's language, or in two
/// languages side by side (FR-4.3).
class BiodataSheet extends StatelessWidget {
  const BiodataSheet({
    super.key,
    required this.biodata,
    required this.schema,
    required this.template,
    required this.header,
    required this.strings,
    this.second,
    this.photo,
    this.watermark = true,
  });

  static const size = Size(595, 842);

  final Biodata biodata;
  final FormSchema schema;
  final BiodataTemplate template;
  final BiodataHeader header;
  final Strings strings;
  final Strings? second;
  final Uint8List? photo;
  final bool watermark;

  Color _c(String name, int fallback) =>
      Color(template.color(name, fallback: fallback));
  Color get primary => _c('primary', 0xFF8B2500);
  Color get accent => _c('accent', 0xFFF59E0B);
  Color get background => _c('background', 0xFFFFFFFF);
  Color get ink => _c('text', 0xFF111111);

  String label(String key) {
    final first = strings.t(key);
    final other = second?.t(key);
    return other == null || other == first ? first : '$first / $other';
  }

  String value(FormFieldDef f, Object? v) {
    final first = f.display(strings, v);
    if (second == null || f.type != 'select') return first;
    final other = f.display(second!, v);
    return other == first ? first : '$first / $other';
  }

  /// Sections with only the fields that have a value. The name is the headline,
  /// so it is not repeated as a row.
  List<(String?, List<FormFieldDef>)> get _filled => [
    for (final (section, fields) in schema.sections)
      if (fields.where(_shown).isNotEmpty)
        (section, fields.where(_shown).toList()),
  ];

  bool _shown(FormFieldDef f) {
    final v = biodata.data[f.id];
    return f.id != 'full_name' && v != null && '$v'.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final page = switch (template.layout) {
      'modern' => _modern(),
      'minimal' => _minimal(),
      _ => _classic(),
    };
    return SizedBox.fromSize(
      size: size,
      child: Material(
        color: background,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: ink, fontSize: 10.5, height: 1.35),
          child: page,
        ),
      ),
    );
  }

  /// Scales [child] down to fit the space left, so long biodatas never overflow.
  Widget _fit(Widget child) => LayoutBuilder(
    builder: (context, c) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.topCenter,
      child: SizedBox(width: c.maxWidth, child: child),
    ),
  );

  /// The filled sections from [from] up to [to], as label : value rows.
  Widget _sections({
    double labelWidth = 150,
    Color? titleColor,
    bool underline = true,
    int from = 0,
    int? to,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (section, fields) in _filled.sublist(from, to)) ...[
        if (section != null)
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 4),
            padding: const EdgeInsets.only(bottom: 2),
            decoration: underline
                ? BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: accent, width: 1.2),
                    ),
                  )
                : null,
            child: Text(
              label(section),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: titleColor ?? primary,
              ),
            ),
          ),
        for (final f in fields)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1.5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: labelWidth,
                  child: Text(
                    label(f.labelKey),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const Text(' :  '),
                Expanded(child: Text(value(f, biodata.data[f.id]))),
              ],
            ),
          ),
      ],
    ],
  );

  Widget _photo(double width, {double radius = 4, Color? border}) {
    if (photo == null) return const SizedBox.shrink();
    return Container(
      width: width,
      height: width * 1.25,
      decoration: BoxDecoration(
        border: Border.all(color: border ?? primary, width: 2),
        borderRadius: BorderRadius.circular(radius + 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.memory(photo!, fit: BoxFit.cover, gaplessPlayback: true),
      ),
    );
  }

  Widget _headerLines(Color color, {bool shloka = true}) {
    final text = header.text(strings, biodata.data);
    return Column(
      children: [
        if (text.isNotEmpty)
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        if (shloka && header.shloka.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              header.shloka,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 8.5,
                fontStyle: FontStyle.italic,
                color: color.withValues(alpha: 0.8),
              ),
            ),
          ),
      ],
    );
  }

  /// The small "Made with bappaapp.com" note at the foot of the page, with
  /// the app's mark.
  Widget _watermark(Color color) {
    if (!watermark) return const SizedBox.shrink();
    const site = 'bappaapp.com';
    final line = strings.t('biodata.made_with', vars: {'site': site});
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        key: const Key('made-with'),
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(2.5),
            child: Image.asset(BrandMark.asset, width: 11, height: 11),
          ),
          const SizedBox(width: 4),
          Text(
            line == 'biodata.made_with' ? site : line,
            style: TextStyle(fontSize: 8, color: color, letterSpacing: 0.2),
          ),
        ],
      ),
    );
  }

  Widget _classic() => Padding(
    padding: const EdgeInsets.all(16),
    child: Container(
      decoration: BoxDecoration(border: Border.all(color: primary, width: 3)),
      padding: const EdgeInsets.all(4),
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: accent, width: 1)),
        padding: const EdgeInsets.fromLTRB(26, 18, 26, 10),
        child: Column(
          children: [
            _headerLines(primary),
            const SizedBox(height: 8),
            Text(
              label('biodata.sheet_title'),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: primary,
                letterSpacing: 1,
              ),
            ),
            Container(
              height: 2,
              width: 120,
              color: accent,
              margin: const EdgeInsets.symmetric(vertical: 6),
            ),
            Expanded(
              child: _fit(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The first section sits beside the photo, so a tall
                        // photo leaves no gap under the name.
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                biodata.name,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: ink,
                                ),
                              ),
                              if (photo != null)
                                _sections(to: _filled.isEmpty ? 0 : 1),
                            ],
                          ),
                        ),
                        if (photo != null) ...[
                          const SizedBox(width: 16),
                          _photo(120),
                        ],
                      ],
                    ),
                    _sections(
                      from: photo != null && _filled.isNotEmpty ? 1 : 0,
                    ),
                  ],
                ),
              ),
            ),
            _watermark(ink.withValues(alpha: 0.5)),
          ],
        ),
      ),
    ),
  );

  Widget _modern() => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        width: 175,
        color: primary,
        padding: const EdgeInsets.fromLTRB(18, 28, 18, 14),
        child: Column(
          children: [
            _headerLines(Colors.white, shloka: false),
            const SizedBox(height: 18),
            if (photo != null) _photo(130, radius: 8, border: accent),
            const SizedBox(height: 14),
            Text(
              biodata.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const Spacer(),
            _watermark(Colors.white70),
          ],
        ),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(26, 28, 26, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label('biodata.sheet_title'),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: primary,
                ),
              ),
              Container(
                height: 4,
                width: 60,
                color: accent,
                margin: const EdgeInsets.only(top: 6, bottom: 4),
              ),
              if (header.shloka.isNotEmpty)
                Text(
                  header.shloka,
                  style: TextStyle(
                    fontSize: 8.5,
                    fontStyle: FontStyle.italic,
                    color: ink.withValues(alpha: 0.7),
                  ),
                ),
              Expanded(child: _fit(_sections(labelWidth: 130))),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _minimal() => Padding(
    padding: const EdgeInsets.fromLTRB(44, 34, 44, 18),
    child: Column(
      children: [
        _headerLines(primary),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    biodata.name,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w300,
                      color: ink,
                    ),
                  ),
                  Text(
                    label('biodata.sheet_title'),
                    style: TextStyle(
                      fontSize: 11,
                      color: primary,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
            _photo(96, border: accent),
          ],
        ),
        Divider(color: accent, thickness: 1, height: 20),
        Expanded(child: _fit(_sections(labelWidth: 150, underline: false))),
        _watermark(ink.withValues(alpha: 0.45)),
      ],
    ),
  );
}
