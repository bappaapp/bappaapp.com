import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/widgets.dart';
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
                  RingAvatar(
                    name: user == null
                        ? ''
                        : (user.name.isNotEmpty ? user.name : user.email),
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
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: Icon(Icons.translate, color: scheme.primary),
              title: Text(app.t('profile.language')),
              trailing: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  key: const Key('language-dropdown'),
                  // Only a language that is in the list, or the dropdown
                  // throws (the list is empty until config loads).
                  value:
                      (app.config?.languages ?? const []).any(
                        (l) => l.code == app.lang,
                      )
                      ? app.lang
                      : null,
                  borderRadius: BorderRadius.circular(16),
                  style: text.titleMedium?.copyWith(color: scheme.primary),
                  iconEnabledColor: scheme.primary,
                  items: [
                    for (final l in app.config?.languages ?? const [])
                      DropdownMenuItem(
                        value: l.code,
                        child: Text(l.nativeName),
                      ),
                  ],
                  onChanged: (code) {
                    if (code != null && code != app.lang) {
                      app.chooseLanguage(code);
                    }
                  },
                ),
              ),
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
