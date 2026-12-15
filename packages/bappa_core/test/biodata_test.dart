import 'package:bappa_core/bappa_core.dart';
import 'package:test/test.dart';

void main() {
  final schema = FormSchema.fromJson({
    'fields': [
      {
        'id': 'full_name',
        'type': 'text',
        'label_key': 'n',
        'section_key': 's.personal',
        'required': true,
        'max_length': 4,
      },
      {
        'id': 'birth_date',
        'type': 'date',
        'label_key': 'd',
        'section_key': 's.personal',
      },
      {
        'id': 'rashi',
        'type': 'select',
        'label_key': 'r',
        'section_key': 's.horo',
        'options': ['mesh', 'meen'],
        'option_label_prefix': 'rashi',
      },
      {
        'id': 'birth_time',
        'type': 'time',
        'label_key': 't',
        'section_key': 's.horo',
      },
      {
        'id': 'height_cm',
        'type': 'number',
        'label_key': 'h',
        'section_key': 's.personal',
      },
    ],
  });

  test('sections group consecutive fields', () {
    expect(schema.sections.map((s) => (s.$1, s.$2.length)).toList(), [
      ('s.personal', 2),
      ('s.horo', 2),
      ('s.personal', 1),
    ]);
  });

  test('validate matches the server rules', () {
    expect(
      schema.validate({
        'full_name': 'गणेश',
        'birth_date': '1999-02-28',
        'rashi': 'meen',
        'birth_time': '06:30',
        'height_cm': 170,
      }),
      isEmpty,
    );
    expect(
      schema.validate({
        'full_name': ' ',
        'birth_date': '28-02-1999',
        'rashi': 'leo',
        'birth_time': '6:30',
        'height_cm': -1,
      }),
      {
        'full_name': 'required',
        'birth_date': 'invalid',
        'rashi': 'invalid',
        'birth_time': 'invalid',
        'height_cm': 'invalid',
      },
    );
    expect(
      schema.validate({'full_name': 'Ramchandra'})['full_name'],
      'too_long',
    );
  });

  test('display formats values for the sheet', () {
    final s = Strings('mr', {'rashi.meen': 'मीन'});
    expect(schema.fields[2].display(s, 'meen'), 'मीन');
    expect(schema.fields[1].display(s, '1999-02-08'), '08-02-1999');
    expect(schema.fields[4].display(s, 170.0), '170');
  });

  test('kul devta header names the deity, or falls back to Shri', () {
    final s = Strings('mr', {
      'biodata.header.kuldevta': '॥ श्री {name} प्रसन्न ॥',
      'biodata.header.shri': '॥ श्री ॥',
    });
    const h = BiodataHeader(
      key: 'kuldevta',
      labelKey: 'l',
      textKey: 'biodata.header.kuldevta',
    );
    expect(h.text(s, {'kul_devta': 'खंडोबा'}), '॥ श्री खंडोबा प्रसन्न ॥');
    expect(h.text(s, {}), '॥ श्री ॥');
    expect(const BiodataHeader(key: 'none', labelKey: 'l').text(s, {}), '');
  });

  test('template colours', () {
    const t = BiodataTemplate(
      key: 't',
      layout: 'classic',
      nameKey: 'n',
      colors: {'primary': '#C2410C'},
    );
    expect(t.color('primary'), 0xFFC2410C);
    expect(t.color('missing', fallback: 1), 1);
  });

  test('biodata json round trip keeps an empty second language as null', () {
    final b = Biodata.fromJson({
      'id': 'x',
      'field_set': 'general',
      'template': 't',
      'header': 'ganesh',
      'lang': 'mr',
      'second_lang': '',
      'data': {'full_name': 'राम'},
      'has_photo': true,
      'updated_at': '2026-12-16T00:00:00Z',
    });
    expect(b.secondLang, isNull);
    expect(b.name, 'राम');
    expect(Biodata.fromJson(b.toJson()).hasPhoto, isTrue);
    expect(b.toInput()['second_lang'], '');
  });

  test('biodata status: new ones are drafts, old server data is ready', () {
    final b = Biodata(
      fieldSet: 'general',
      template: 't',
      header: 'h',
      lang: 'mr',
    );
    expect(b.isReady, isFalse);
    expect(b.toInput()['status'], 'draft');
    final old = Biodata.fromJson({
      'field_set': 'general',
      'template': 't',
      'header': 'h',
      'lang': 'mr',
      'data': <String, Object?>{},
    });
    expect(old.isReady, isTrue);
  });
}
