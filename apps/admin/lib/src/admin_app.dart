import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import 'login_page.dart';
import 'shell.dart';

/// The logged-in admin. The token stays in memory only, so closing the tab logs out.
class AdminSession extends ChangeNotifier {
  AdminSession(this.api);

  final BappaApi api;
  User? user;

  bool get loggedIn => user != null;

  void signIn(Session s) {
    api.client.token = s.token;
    user = s.user;
    notifyListeners();
  }

  void signOut() {
    api.client.token = null;
    user = null;
    notifyListeners();
  }
}

class AdminScope extends InheritedNotifier<AdminSession> {
  const AdminScope({
    super.key,
    required AdminSession session,
    required super.child,
  }) : super(notifier: session);

  static AdminSession of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AdminScope>()!.notifier!;
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key, required this.session});

  final AdminSession session;

  @override
  Widget build(BuildContext context) {
    return AdminScope(
      session: session,
      child: ListenableBuilder(
        listenable: session,
        builder: (context, _) => MaterialApp(
          title: 'BappaApp Admin',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFFF9933),
            ),
          ),
          home: session.loggedIn ? const AdminShell() : const LoginPage(),
        ),
      ),
    );
  }
}
