import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import 'login_screen.dart';

/// The user's account and the app language.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final user = app.user;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('profile.title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: scheme.primaryContainer,
                    child: Icon(
                      Icons.person_rounded,
                      size: 40,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (user != null) ...[
                    if (user.name.isNotEmpty)
                      Text(user.name, style: text.titleLarge),
                    Text(
                      user.email,
                      style: user.name.isEmpty
                          ? text.titleLarge
                          : text.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                    ),
                  ] else ...[
                    Text(
                      app.t('profile.guest'),
                      style: text.titleMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => ensureLoggedIn(context),
                      child: Text(app.t('auth.title')),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              app.t('profile.language'),
              style: text.titleSmall?.copyWith(color: scheme.primary),
            ),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final l in app.config?.languages ?? const [])
                  ListTile(
                    leading: const Icon(Icons.translate),
                    title: Text(l.nativeName),
                    trailing: l.code == app.lang
                        ? Icon(Icons.check_circle, color: scheme.primary)
                        : null,
                    onTap: () => app.chooseLanguage(l.code),
                  ),
              ],
            ),
          ),
          if (user != null) ...[
            const SizedBox(height: 24),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: Icon(Icons.logout, color: scheme.error),
                title: Text(
                  app.t('profile.sign_out'),
                  style: TextStyle(color: scheme.error),
                ),
                onTap: app.signOut,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
