import 'package:bappa_core/bappa_core.dart';
import 'package:test/test.dart';

void main() {
  final s = Strings('mr', {
    'home.title': 'आजचे दर्शन',
    'jap.today': 'आज {count} जप',
    'jap.malas.one': '{count} mala',
    'jap.malas.other': '{count} माळा',
    'greet': 'नमस्कार {name}',
  });

  test('plain lookup', () => expect(s.t('home.title'), 'आजचे दर्शन'));

  test(
    'missing key shows the key',
    () => expect(s.t('nope.missing'), 'nope.missing'),
  );

  test('variables', () {
    expect(s.t('greet', vars: {'name': 'Ramesh'}), 'नमस्कार Ramesh');
    expect(
      s.t('greet'),
      'नमस्कार {name}',
      reason: 'unknown placeholders stay visible',
    );
  });

  test(
    'count fills {count}',
    () => expect(s.t('jap.today', count: 54), 'आज 54 जप'),
  );

  test('plurals pick .one or .other', () {
    expect(s.t('jap.malas', count: 1), '1 mala');
    expect(s.t('jap.malas', count: 3), '3 माळा');
  });

  test('json round trip', () {
    final back = Strings.fromJson(s.toJson());
    expect(back.t('home.title'), 'आजचे दर्शन');
    expect(back.lang, 'mr');
  });
}
