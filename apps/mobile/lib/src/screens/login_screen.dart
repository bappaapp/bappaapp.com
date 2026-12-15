import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Opens the login screen unless the user is logged in. Returns whether they are.
Future<bool> ensureLoggedIn(BuildContext context) async {
  if (AppScope.read(context).loggedIn) return true;
  final ok = await Navigator.of(context)
      .push<bool>(MaterialPageRoute(builder: (_) => const LoginScreen()));
  return ok ?? false;
}

/// Phone OTP login. Ten digits are taken as an Indian number (+91).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  bool _sent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  String get _e164 {
    final digits = _phone.text.replaceAll(RegExp(r'[^0-9+]'), '');
    return digits.length == 10 && !digits.startsWith('+')
        ? '+91$digits'
        : digits;
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final app = AppScope.read(context);
    try {
      await action();
    } on ApiException catch (e) {
      setState(
        () => _error = e.code == 'invalid_code'
            ? app.t('auth.wrong_code')
            : e.message,
      );
    } catch (_) {
      setState(() => _error = app.t('common.error'));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _send() => _run(() async {
    final devCode = await AppScope.read(context).api.requestOtp(_e164);
    if (devCode != null) _code.text = devCode; // dev backend only
    setState(() => _sent = true);
  });

  Future<void> _verify() => _run(() async {
    final app = AppScope.read(context);
    final nav = Navigator.of(context);
    await app.signIn(await app.api.verifyOtp(_e164, _code.text.trim()));
    nav.pop(true);
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          PageHeader(
            title: app.t('auth.title'),
            subtitle: app.t('auth.why'),
            gradient: Gradients.dusk,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(
                  child: GradientBadge(
                    icon: Icons.lock_rounded,
                    gradient: Gradients.sunrise,
                    size: 72,
                  ),
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _phone,
                  enabled: !_sent,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(fontSize: 18, letterSpacing: 1),
                  decoration: InputDecoration(
                    labelText: app.t('auth.phone'),
                    prefixIcon: const Icon(Icons.phone_iphone_rounded),
                    prefixText: '+91 ',
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  child: _sent
                      ? Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: TextField(
                            controller: _code,
                            autofocus: true,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 26,
                              letterSpacing: 12,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              labelText: app.t('auth.code'),
                              counterText: '',
                            ),
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: scheme.error,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _error!,
                            style: TextStyle(color: scheme.error),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: _busy ? null : (_sent ? _verify : _send),
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(app.t(_sent ? 'auth.verify' : 'auth.send_code')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
