import 'dart:async';

import 'package:bappa_core/bappa_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_app.dart';
import 'google_button.dart';
import 'widgets.dart';

/// Login with Google; a dev backend also offers an email login.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static Future<void>? _googleInit;

  final _email = TextEditingController();
  AuthProviders? _providers;
  bool _googleReady = false;
  bool _busy = false;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _events;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _events?.cancel();
    _email.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final session = AdminScope.of(context);
    await runAction(context, () async {
      final p = await session.api.authProviders();
      if (mounted) setState(() => _providers = p);
      if (p.googleClientId.isEmpty) return;
      await (_googleInit ??= GoogleSignIn.instance.initialize(
        clientId: p.googleClientId,
      ));
      _events = GoogleSignIn.instance.authenticationEvents.listen((e) {
        final token = e is GoogleSignInAuthenticationEventSignIn
            ? e.user.authentication.idToken
            : null;
        if (token != null) _logIn(() => session.api.googleLogin(token));
      });
      if (mounted) setState(() => _googleReady = true);
    });
  }

  Future<void> _logIn(Future<Session> Function() login) async {
    final session = AdminScope.of(context);
    setState(() => _busy = true);
    await runAction(context, () async {
      final s = await login();
      if (!s.user.isStaff) {
        session.api.client.token = null;
        throw Exception(
          'This account has no admin access. Ask an admin to grant you a role.',
        );
      }
      session.signIn(s);
    });
    if (mounted) setState(() => _busy = false);
  }

  void _devLogin() {
    final email = _email.text.trim();
    if (email.isEmpty) return;
    _logIn(() => AdminScope.of(context).api.devLogin(email));
  }

  @override
  Widget build(BuildContext context) {
    final p = _providers;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'BappaApp Admin',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 24),
                    if (p == null || _busy)
                      const Center(child: CircularProgressIndicator())
                    else if (_googleReady)
                      Center(child: googleWebButton())
                    else if (!p.devLogin)
                      const Text('Google login is not set up on this server.'),
                    if (p != null && p.devLogin) ...[
                      const SizedBox(height: 24),
                      TextField(
                        controller: _email,
                        decoration: const InputDecoration(
                          labelText: 'Email (dev login)',
                          hintText: 'admin@bappaapp.local',
                        ),
                        keyboardType: TextInputType.emailAddress,
                        onSubmitted: (_) => _devLogin(),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _devLogin,
                        child: const Text('Log in'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
