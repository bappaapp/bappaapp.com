import 'package:bappa_core/bappa_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import 'biodata_sheet.dart';

/// The style step of the biodata maker: every design drawn full size with the
/// user's own details, one per page. The user swipes between them. Locked
/// (premium) designs are shown too, dimmed under a lock, but can't be chosen.
/// Below: the top line and the languages, which every preview follows.
class BiodataStylePage extends StatefulWidget {
  const BiodataStylePage({
    super.key,
    required this.biodata,
    required this.schema,
    required this.strings,
    required this.photo,
    required this.initial,
    required this.onViewed,
    required this.onHeader,
    required this.onLang,
    required this.onSecondLang,
  });

  final Biodata biodata;
  final FormSchema schema;

  /// The sheet's languages, once loaded.
  final (Strings, Strings?)? strings;
  final Uint8List? photo;

  /// Key of the design to open on.
  final String initial;

  /// The design swiped into view.
  final ValueChanged<BiodataTemplate> onViewed;
  final ValueChanged<String> onHeader;
  final ValueChanged<String> onLang;
  final ValueChanged<String?> onSecondLang;

  @override
  State<BiodataStylePage> createState() => _BiodataStylePageState();
}

class _BiodataStylePageState extends State<BiodataStylePage> {
  late final PageController _pages;
  int _index = 0;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final templates = AppScope.read(context).biodataCatalog!.templates;
    _index = templates
        .indexWhere((t) => t.key == widget.initial)
        .clamp(0, templates.length - 1);
    _pages = PageController(initialPage: _index, viewportFraction: 0.8);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int i) => _pages.animateToPage(
    i,
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final catalog = app.biodataCatalog!;
    final templates = catalog.templates;
    final scheme = Theme.of(context).colorScheme;
    final s = widget.strings;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Icon(Icons.swipe_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  app.t('biodata.style_hint'),
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
              Text(
                '${_index + 1} / ${templates.length}',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: s == null
              ? const Center(child: CircularProgressIndicator())
              : PageView.builder(
                  key: const Key('style-pages'),
                  controller: _pages,
                  itemCount: templates.length,
                  onPageChanged: (i) {
                    setState(() => _index = i);
                    widget.onViewed(templates[i]);
                  },
                  itemBuilder: (context, i) => _StylePreview(
                    key: Key('template-${templates[i].key}'),
                    template: templates[i],
                    label: app.t(templates[i].nameKey),
                    lockedLabel: app.t('biodata.premium'),
                    current: i == _index,
                    onTap: i == _index ? null : () => _go(i),
                    sheet: BiodataSheet(
                      biodata: widget.biodata,
                      schema: widget.schema,
                      template: templates[i],
                      header: catalog.header(widget.biodata.header),
                      strings: s.$1,
                      second: s.$2,
                      photo: widget.photo,
                    ),
                  ),
                ),
        ),
        _Dots(
          count: templates.length,
          index: _index,
          locked: [for (final t in templates) t.premium],
          onTap: _go,
        ),
        _options(app, catalog),
      ],
    );
  }

  /// Top line and languages, in a compact panel under the previews.
  Widget _options(AppState app, BiodataCatalog catalog) {
    final b = widget.biodata;
    final languages = (app.config?.languages ?? const <Language>[])
        .where((l) => l.status != 'draft')
        .toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Text(
                  app.t('biodata.header'),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(width: 8),
                for (final h in catalog.headers)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('header-${h.key}'),
                      label: Text(app.t(h.labelKey)),
                      selected: h.key == b.header,
                      onSelected: (_) => widget.onHeader(h.key),
                    ),
                  ),
              ],
            ),
          ),
          if (languages.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('lang=${b.lang}'),
                    initialValue: b.lang,
                    isExpanded: true,
                    isDense: true,
                    decoration: InputDecoration(
                      labelText: app.t('biodata.language'),
                      isDense: true,
                    ),
                    items: [
                      for (final l in languages)
                        DropdownMenuItem(
                          value: l.code,
                          child: Text(l.nativeName),
                        ),
                    ],
                    onChanged: (v) => v == null ? null : widget.onLang(v),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    key: ValueKey('second=${b.secondLang}/${b.lang}'),
                    initialValue: b.secondLang,
                    isExpanded: true,
                    isDense: true,
                    decoration: InputDecoration(
                      labelText: app.t('biodata.second_language'),
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem(child: Text(app.t('biodata.none'))),
                      for (final l in languages)
                        if (l.code != b.lang)
                          DropdownMenuItem(
                            value: l.code,
                            child: Text(l.nativeName),
                          ),
                    ],
                    onChanged: widget.onSecondLang,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One design, as large as the page allows, with its name below. Locked
/// designs are dimmed under a lock badge.
class _StylePreview extends StatelessWidget {
  const _StylePreview({
    super.key,
    required this.template,
    required this.label,
    required this.lockedLabel,
    required this.current,
    required this.sheet,
    this.onTap,
  });

  final BiodataTemplate template;
  final String label, lockedLabel;
  final bool current;
  final Widget sheet;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final locked = template.premium;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 220),
        scale: current ? 1 : 0.92,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 4),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio:
                        BiodataSheet.size.width / BiodataSheet.size.height,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: current && !locked
                            ? Border.all(color: scheme.primary, width: 2.5)
                            : null,
                        boxShadow: const [
                          BoxShadow(blurRadius: 14, color: Color(0x33000000)),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            IgnorePointer(child: FittedBox(child: sheet)),
                            if (locked) ...[
                              const ColoredBox(color: Color(0x66000000)),
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.inverseSurface,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.lock_rounded,
                                        size: 18,
                                        color: scheme.onInverseSurface,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          lockedLabel,
                                          style: TextStyle(
                                            color: scheme.onInverseSurface,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (locked) ...[
                    Icon(
                      Icons.lock_rounded,
                      size: 15,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: current ? FontWeight.w700 : null,
                        color: current ? scheme.primary : null,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One dot per design, the one in view drawn long; locked designs get a
/// hollow dot.
class _Dots extends StatelessWidget {
  const _Dots({
    required this.count,
    required this.index,
    required this.locked,
    required this.onTap,
  });

  final int count, index;
  final List<bool> locked;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            GestureDetector(
              onTap: () => onTap(i),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: i == index ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: i == index
                        ? scheme.primary
                        : locked[i]
                        ? Colors.transparent
                        : scheme.outlineVariant,
                    border: locked[i] && i != index
                        ? Border.all(color: scheme.outline)
                        : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
