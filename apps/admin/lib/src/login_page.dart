import 'package:material_ui/material_ui.dart';

import 'admin_app.dart';
import 'widgets.dart';

/// Phone OTP login. In dev the backend returns the code and it is filled in.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _phone = TextEditingController(text: '+91');
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    final session = AdminScope.of(context);
    setState(() => _busy = true);
    final ok = await runAction(context, () async {
      final devCode = await session.api.requestOtp(_phone.text.trim());
      if (devCode != null) _code.text = devCode;
    });
    setState(() {
      _busy = false;
      _codeSent = _codeSent || ok;
    });
  }

  Future<void> _verify() async {
    final session = AdminScope.of(context);
    setState(() => _busy = true);
    await runAction(context, () async {
      final s = await session.api.verifyOtp(
        _phone.text.trim(),
        _code.text.trim(),
      );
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

  @override
  Widget build(BuildContext context) {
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
                    TextField(
                      controller: _phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone number',
                        hintText: '+919800000000',
                      ),
                      keyboardType: TextInputType.phone,
                      enabled: !_codeSent,
                      onSubmitted: (_) => _requestCode(),
                    ),
                    if (_codeSent) ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: _code,
                        decoration: const InputDecoration(labelText: 'Code'),
                        keyboardType: TextInputType.number,
                        autofocus: true,
                        onSubmitted: (_) => _verify(),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : (_codeSent ? _verify : _requestCode),
                      child: Text(_codeSent ? 'Log in' : 'Send code'),
                    ),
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
