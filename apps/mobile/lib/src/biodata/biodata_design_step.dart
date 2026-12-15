import 'package:bappa_core/bappa_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/widgets.dart';
import 'biodata_sheet.dart';

/// Step 2 of the biodata maker: the user's own biodata, large, above a row of
/// designs drawn with their details, plus the top line and languages.
class BiodataDesignStep extends StatelessWidget {
  const BiodataDesignStep({
    super.key,
    required this.biodata,
    required this.schema,
    required this.strings,
    required this.photo,
    required this.onTemplate,
    required this.onHeader,
    required this.onLang,
    required this.onSecondLang,
  });

  final Biodata biodata;
  final FormSchema schema;

  /// The sheet's languages, once loaded.
  final (Strings, Strings?)? strings;
  final Uint8List? photo;
  final ValueChanged<BiodataTemplate> onTemplate;
  final ValueChanged<String> onHeader;
  final ValueChanged<String> onLang;
  final ValueChanged<String?> onSecondLang;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final catalog = app.biodataCatalog!;
    final scheme = Theme.of(context).colorScheme;
    final s = strings;
    return Column(
      children: [
        // The biodata as it will be shared, updating with every choice.
        Expanded(
          child: Container(
            width: double.infinity,
            color: scheme.surfaceContainer,
            padding: const EdgeInsets.all(16),
            child: s == null
                ? const Center(child: CircularProgressIndicator())
                : FittedBox(
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        boxShadow: [
                          BoxShadow(blurRadius: 16, color: Color(0x33000000)),
                        ],
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: _sheet(
                          catalog,
                          catalog.template(biodata.template),
                          s,
                          key: ValueKey(biodata.template),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        SizedBox(
          height: 300,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            children: [
              Text(
                app.t('biodata.design_hint'),
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 148,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final t in catalog.templates)
                      _TemplateThumb(
                        template: t,
                        selected: t.key == biodata.template,
                        label: app.t(t.nameKey),
                        onTap: () => onTemplate(t),
                        child: s == null
                            ? null
                            : _sheet(catalog, t, s, watermark: false),
                      ),
                  ],
                ),
              ),
              SectionHeader(
                app.t('biodata.header'),
                padding: const EdgeInsets.only(top: 14, bottom: 8),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final h in catalog.headers)
                    ChoiceChip(
                      key: Key('header-${h.key}'),
                      label: Text(app.t(h.labelKey)),
                      selected: h.key == biodata.header,
                      onSelected: (_) => onHeader(h.key),
                    ),
                ],
              ),
              ..._languages(app),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sheet(
    BiodataCatalog catalog,
    BiodataTemplate t,
    (Strings, Strings?) s, {
    bool watermark = true,
    Key? key,
  }) => BiodataSheet(
    key: key,
    biodata: biodata,
    schema: schema,
    template: t,
    header: catalog.header(biodata.header),
    strings: s.$1,
    second: s.$2,
    photo: photo,
    watermark: watermark,
  );

  List<Widget> _languages(AppState app) {
    final languages = (app.config?.languages ?? const <Language>[])
        .where((l) => l.status != 'draft')
        .toList();
    if (languages.isEmpty) return const [];
    return [
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              key: ValueKey('lang=${biodata.lang}'),
              initialValue: biodata.lang,
              isExpanded: true,
              decoration: InputDecoration(labelText: app.t('biodata.language')),
              items: [
                for (final l in languages)
                  DropdownMenuItem(value: l.code, child: Text(l.nativeName)),
              ],
              onChanged: (v) => v == null ? null : onLang(v),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonFormField<String?>(
              key: ValueKey('second=${biodata.secondLang}/${biodata.lang}'),
              initialValue: biodata.secondLang,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: app.t('biodata.second_language'),
              ),
              items: [
                DropdownMenuItem(child: Text(app.t('biodata.none'))),
                for (final l in languages)
                  if (l.code != biodata.lang)
                    DropdownMenuItem(value: l.code, child: Text(l.nativeName)),
              ],
              onChanged: onSecondLang,
            ),
          ),
        ],
      ),
    ];
  }
}

/// One design, drawn small with the user's own details.
class _TemplateThumb extends StatelessWidget {
  const _TemplateThumb({
    required this.template,
    required this.selected,
    required this.label,
    required this.onTap,
    this.child,
  });

  final BiodataTemplate template;
  final bool selected;
  final String label;
  final VoidCallback onTap;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Pressable(
        onTap: onTap,
        child: Column(
          children: [
            AnimatedContainer(
              key: Key('template-${template.key}'),
              duration: const Duration(milliseconds: 200),
              width: 86,
              height: 120,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? scheme.primary : scheme.outlineVariant,
                  width: selected ? 2.5 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: Color(
                        template.color('background', fallback: 0xFFFFFFFF),
                      ),
                    ),
                    if (child != null)
                      IgnorePointer(
                        child: FittedBox(fit: BoxFit.cover, child: child),
                      ),
                    if (template.premium)
                      Positioned(
                        right: 4,
                        top: 4,
                        child: CircleAvatar(
                          radius: 11,
                          backgroundColor: scheme.inverseSurface,
                          child: Icon(
                            Icons.lock_rounded,
                            size: 13,
                            color: scheme.onInverseSurface,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: 86,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : null,
                  color: selected ? scheme.primary : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
