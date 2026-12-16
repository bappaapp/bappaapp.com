import 'dart:async';

import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../auth/google_auth.dart';
import '../auth/google_button.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Opens the login screen unless the user is logged in. Returns whether they are.
Future<bool> ensureLoggedIn(BuildContext context) async {
  if (AppScope.read(context).loggedIn) return true;
  final ok = await Navigator.of(context)
      .push<bool>(MaterialPageRoute(builder: (_) => const LoginScreen()));
  return ok ?? false;
}

/// Login with Google. A dev backend also offers an email login, so the app
/// can be tried locally without Google set up.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  AuthProviders? _providers;
  bool _googleReady = false;
  bool _busy = false;
  String? _error;
  StreamSubscription<String>? _tokens;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _tokens?.cancel();
    _email.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final app = AppScope.read(context);
    try {
      final p = await app.api.authProviders();
      if (!mounted) return;
      setState(() => _providers = p);
      if (p.googleClientId.isNotEmpty) {
        await GoogleAuth.ensureReady(p.googleClientId);
        _tokens = GoogleAuth.idTokens().listen(
          (t) => _run(() => app.api.googleLogin(t)),
        );
        if (mounted) setState(() => _googleReady = true);
      }
    } catch (_) {
      if (mounted) setState(() => _error = app.t('common.error'));
    }
  }

  Future<void> _run(Future<Session> Function() login) async {
    if (_busy) return;
    final app = AppScope.read(context);
    final nav = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await app.signIn(await login());
      nav.pop(true);
      return;
    } on ApiException catch (e) {
      _error = e.code == 'invalid_token' ? app.t('auth.failed') : e.message;
    } catch (_) {
      _error = app.t('auth.failed');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _googleButton() async {
    try {
      await GoogleAuth.authenticate(); // the token arrives on the stream
    } catch (_) {
      // Closing Google's sheet lands here too; nothing to report.
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final p = _providers;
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
                if (p == null && _error == null || _busy)
                  const Center(child: CircularProgressIndicator())
                else if (_googleReady)
                  GoogleAuth.canAuthenticate
                      ? FilledButton.icon(
                          onPressed: _googleButton,
                          icon: const Icon(Icons.account_circle_rounded),
                          label: Text(app.t('auth.google')),
                        )
                      : Center(child: googleWebButton())
                else if (p != null && !p.devLogin)
                  Text(
                    app.t('auth.unavailable'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                if (p != null && p.devLogin && !_busy) ...[
                  const SizedBox(height: 24),
                  TextField(
                    key: const Key('dev-email'),
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email (dev login)',
                      prefixIcon: Icon(Icons.alternate_email),
                    ),
                    onSubmitted: (_) => _devLogin(),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _devLogin,
                    child: const Text('Dev login'),
                  ),
                ],
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _devLogin() {
    final email = _email.text.trim();
    if (email.isEmpty) return;
    _run(() => AppScope.read(context).api.devLogin(email));
  }
}
