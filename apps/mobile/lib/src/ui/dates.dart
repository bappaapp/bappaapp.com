import 'package:bappa_core/bappa_core.dart';

/// YYYY-MM-DD for [d], as the API takes dates.
String isoDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// "रविवार, 24 जानेवारी 2027": weekday and month written out in the user's
/// language, or 24-01-2027 when those strings are missing.
String longDate(Strings s, DateTime d, {bool year = true}) {
  if (!s.has('month.1') || !s.has('weekday.1')) {
    return FormFieldDef.formatDate(d);
  }
  return '${s.t('weekday.${d.weekday}')}, ${d.day} ${s.t('month.${d.month}')}'
      '${year ? ' ${d.year}' : ''}';
}
