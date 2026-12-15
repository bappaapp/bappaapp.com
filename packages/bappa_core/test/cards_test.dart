import 'package:bappa_core/bappa_core.dart';
import 'package:test/test.dart';

void main() {
  final catalog = CardCatalog.fromJson({
    'designs': [
      {
        'key': 'marigold',
        'layout': 'festive',
        'name_key': 'card.design.marigold',
        'colors': {'primary': '#C2410C', 'accent': 'oops'},
      },
      {
        'key': 'night_gold',
        'layout': 'night',
        'name_key': 'card.design.night_gold',
        'colors': {'primary': '#3A0D2A'},
      },
    ],
    'occasions': [
      {
        'key': 'diwali',
        'kind': 'greeting',
        'name_key': 'card.occasion.diwali',
        'title_key': 'card.title.diwali',
        'form': 'card_greeting',
        'motif': 'diya',
        'message_keys': ['card.msg.diwali.1'],
        'designs': ['night_gold', 'missing', 'marigold'],
      },
      {
        'key': 'griha_pravesh',
        'kind': 'invite',
        'name_key': 'n',
        'title_key': 't',
        'form': 'card_invite',
        'motif': 'kalash',
        'designs': ['marigold'],
      },
    ],
  });

  test('groups occasions by kind', () {
    expect(catalog.ofKind('greeting').map((o) => o.key), ['diwali']);
    expect(catalog.ofKind('invite').single.isInvite, isTrue);
  });

  test('designs follow the occasion order and skip unknown keys', () {
    final diwali = catalog.ofKind('greeting').single;
    expect(catalog.designsFor(diwali).map((d) => d.key), [
      'night_gold',
      'marigold',
    ]);
  });

  test('colours parse, with a fallback for bad values', () {
    final d = catalog.designs.first;
    expect(d.color('primary'), 0xFFC2410C);
    expect(d.color('accent', fallback: 1), 1);
    expect(d.color('text', fallback: 2), 2);
  });
}
