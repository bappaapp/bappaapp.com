import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/dates.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// The home screen's "today's panchang" card: the lunar date, then tithi,
/// nakshatra, yoga and karana with the times they end, then sunrise, sunset
/// and Rahu kaal.
class PanchangSection extends StatelessWidget {
  const PanchangSection({super.key, required this.config});
  final SectionConfig config;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => app.ensurePanchangFresh(),
    );
    final p = app.panchang;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: p == null
            ? _loading(app)
            : PanchangCard(key: ValueKey('panchang-${p.date}'), panchang: p),
      ),
    );
  }

  Widget _loading(AppState app) => GradientPanel(
    key: const ValueKey('panchang-loading'),
    gradient: Gradients.kumkum,
    padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
    child: Row(
      children: [
        Expanded(
          child: Text(
            app.t('panchang.title'),
            style: const TextStyle(fontFamily: displayFont, fontSize: 26),
          ),
        ),
        const Icon(Icons.calendar_month_rounded, size: 40),
      ],
    ),
  );
}

class PanchangCard extends StatelessWidget {
  const PanchangCard({super.key, required this.panchang, this.bare = false});
  final Panchang panchang;

  /// Without the card and its title row, for the panchang story, which has
  /// its own background, title and date.
  final bool bare;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = panchang;
    final date = DateTime.tryParse(p.date);
    final masa = app.t(p.masa.key);
    final tithi = app.t(p.tithi.key);
    // Purnima and amavasya are named for themselves; other tithis take
    // their paksha: "मार्गशीर्ष शुद्ध अष्टमी".
    final lunarDate = [
      p.adhik ? app.t('panchang.adhik', vars: {'masa': masa}) : masa,
      if (!p.isPurnimaOrAmavasya) app.t('paksha.${p.paksha}'),
      tithi,
    ].join(' ');
    final year = [
      app.t(
        'panchang.year',
        vars: {'shaka': p.shaka, 'samvatsara': app.t(p.samvatsara.key)},
      ),
      app.t('panchang.ritu', vars: {'ritu': app.t('ritu.${p.ritu}')}),
    ].join(' · ');

    final body = Column(
      crossAxisAlignment: bare
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        if (!bare)
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: Palette.marigold.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  app.t('panchang.title'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Palette.marigold,
                  ),
                ),
              ),
              const Spacer(),
              if (date != null)
                Flexible(
                  child: Text(
                    longDate(app.strings, date, year: false),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: Colors.white70),
                  ),
                ),
            ],
          ),
        if (!bare) const SizedBox(height: 12),
        Text(
          lunarDate,
          key: bare ? null : const Key('panchang-date'),
          textAlign: bare ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontFamily: displayFont,
            fontSize: bare ? 30 : 27,
            height: 1.25,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          year,
          textAlign: bare ? TextAlign.center : TextAlign.start,
          style: const TextStyle(fontSize: 13, color: Colors.white70),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  _Limb('panchang.tithi', tithi, p.tithi.endsAt, p.date),
                  _Limb(
                    'panchang.nakshatra',
                    app.t(p.nakshatra.key),
                    p.nakshatra.endsAt,
                    p.date,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _Limb(
                    'panchang.yoga',
                    app.t(p.yoga.key),
                    p.yoga.endsAt,
                    p.date,
                  ),
                  _Limb(
                    'panchang.karana',
                    app.t(p.karana.key),
                    p.karana.endsAt,
                    p.date,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _Time(
              Icons.wb_twilight_rounded,
              'panchang.sunrise',
              clock12Of(app.strings, p.sunrise),
            ),
            _Time(
              Icons.nights_stay_rounded,
              'panchang.sunset',
              clock12Of(app.strings, p.sunset),
            ),
            _Time(
              Icons.do_not_disturb_on_outlined,
              'panchang.rahu_kaal',
              clock12Of(app.strings, p.rahuStart, to: p.rahuEnd),
              flex: 4,
            ),
          ],
        ),
      ],
    );
    if (bare) {
      return DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: IconTheme.merge(
          data: const IconThemeData(color: Colors.white),
          child: body,
        ),
      );
    }
    return GradientPanel(
      key: const Key('panchang-card'),
      gradient: Gradients.kumkum,
      mandalaSize: 260,
      mandalaAlignment: const Alignment(1.5, -1.3),
      mandalaOpacity: 0.07,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: body,
    );
  }
}

/// One limb: its label, its name, and until when it holds.
class _Limb extends StatelessWidget {
  const _Limb(this.labelKey, this.name, this.endsAt, this.date);

  final String labelKey, name, date;
  final DateTime? endsAt;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final end = endsAt?.toLocal();
    String? until;
    if (end != null) {
      final time = clock12(app.strings, end.hour, end.minute);
      until = app.t(
        isoDate(end) == date ? 'panchang.until' : 'panchang.until_tomorrow',
        vars: {'time': time},
      );
    }
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            app.t(labelKey),
            style: const TextStyle(
              fontSize: 12,
              color: Palette.marigold,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
          if (until != null)
            Text(
              until,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
        ],
      ),
    );
  }
}

class _Time extends StatelessWidget {
  const _Time(this.icon, this.labelKey, this.value, {this.flex = 3});

  final IconData icon;
  final String labelKey, value;
  final int flex;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Expanded(
      flex: flex,
      child: Row(
        children: [
          Icon(icon, size: 18, color: Palette.marigold),
          const SizedBox(width: 6),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.t(labelKey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
