import 'dart:convert';

import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../screens/login_screen.dart';
import 'biodata_editor_screen.dart';

/// The user's saved biodatas. Needs login, because biodatas are private and
/// kept on the server so they survive a phone change.
class BiodataListScreen extends StatefulWidget {
  const BiodataListScreen({super.key});

  @override
  State<BiodataListScreen> createState() => _BiodataListScreenState();
}

class _BiodataListScreenState extends State<BiodataListScreen> {
  List<Biodata>? _items;
  bool _loading = false;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_items == null && !_loading && AppScope.read(context).loggedIn) _load();
  }

  String _cacheKey(AppState app) => 'biodatas.${app.user!.id}';

  Future<void> _load() async {
    final app = AppScope.read(context);
    if (!app.loggedIn) return;
    setState(() {
      _loading = true;
      _failed = false;
      final cached = app.prefs.getString(_cacheKey(app));
      if (cached != null && _items == null) {
        _items = [
          for (final j in jsonDecode(cached) as List)
            Biodata.fromJson(j as Map<String, dynamic>),
        ];
      }
    });
    try {
      final items = await app.api.biodatas();
      await app.prefs.setString(
        _cacheKey(app),
        jsonEncode([for (final b in items) b.toJson()]),
      );
      if (mounted) setState(() => _items = items);
    } on ApiException catch (e) {
      if (e.status == 401) await app.signOut();
      if (mounted) setState(() => _failed = _items == null);
    } catch (_) {
      if (mounted) setState(() => _failed = _items == null);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open([Biodata? b]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BiodataEditorScreen(biodata: b)),
    );
    if (changed == true) _load();
  }

  Future<void> _delete(Biodata b) async {
    final app = AppScope.read(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(app.t('biodata.delete_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(app.t('common.cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.t('biodata.delete')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await app.api.deleteBiodata(b.id!);
      setState(() => _items?.removeWhere((x) => x.id == b.id));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(app.t('common.error'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      floatingActionButton: app.loggedIn
          ? FloatingActionButton.extended(
              onPressed: () => _open(),
              icon: const Icon(Icons.add),
              label: Text(app.t('biodata.new')),
            )
          : null,
      body: Column(
        children: [
          PageHeader(
            title: app.t('biodata.my_list'),
            gradient: Gradients.rose,
            subtitle: app.loggedIn ? app.t('biodata.private_note') : null,
          ),
          Expanded(child: !app.loggedIn ? _loginPrompt(app) : _body(app)),
        ],
      ),
    );
  }

  Widget _loginPrompt(AppState app) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const GradientBadge(
            icon: Icons.lock_rounded,
            gradient: Gradients.rose,
            size: 72,
          ),
          const SizedBox(height: 20),
          Text(app.t('auth.why'), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              if (await ensureLoggedIn(context)) _load();
            },
            child: Text(app.t('auth.title')),
          ),
        ],
      ),
    ),
  );

  Widget _body(AppState app) {
    final items = _items;
    if (items == null) {
      if (_failed) {
        return Center(
          child: OutlinedButton(
            onPressed: _load,
            child: Text(app.t('common.retry')),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }
    final catalog = app.biodataCatalog;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  const GradientBadge(
                    icon: Icons.favorite_rounded,
                    gradient: Gradients.rose,
                    size: 72,
                  ),
                  const SizedBox(height: 16),
                  Text(app.t('biodata.empty'), textAlign: TextAlign.center),
                ],
              ),
            ),
          for (final (i, b) in items.indexed)
            FadeSlideIn(
              index: i,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                    leading: _TemplateBadge(
                      template:
                          catalog?.templates.any((t) => t.key == b.template) ??
                              false
                          ? catalog!.template(b.template)
                          : null,
                    ),
                    title: Text(
                      b.name.isEmpty ? app.t('biodata.new') : b.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 17,
                      ),
                    ),
                    subtitle: Text.rich(
                      TextSpan(
                        children: [
                          if (!b.isReady)
                            TextSpan(
                              text: '${app.t('biodata.draft')} · ',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          TextSpan(
                            text: [
                              if (b.isReady)
                                app.t('biodata.template.${b.template}'),
                              if (b.updatedAt != null)
                                FormFieldDef.formatDate(b.updatedAt!),
                            ].join(' · '),
                          ),
                        ],
                      ),
                    ),
                    onTap: () => _open(b),
                    trailing: PopupMenuButton<String>(
                      onSelected: (_) => _delete(b),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(app.t('biodata.delete')),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A small A4 page in the biodata's design colours.
class _TemplateBadge extends StatelessWidget {
  const _TemplateBadge({this.template});

  final BiodataTemplate? template;

  @override
  Widget build(BuildContext context) {
    final t = template;
    final primary = Color(
      t?.color('primary', fallback: 0xFFD84315) ?? 0xFFD84315,
    );
    final accent = Color(
      t?.color('accent', fallback: 0xFFFFB300) ?? 0xFFFFB300,
    );
    final paper = Color(
      t?.color('background', fallback: 0xFFFFFFFF) ?? 0xFFFFFFFF,
    );
    return Container(
      width: 44,
      height: 58,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: primary, width: 2),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 5, color: accent),
          const SizedBox(height: 4),
          for (var i = 0; i < 4; i++)
            Container(
              height: 2.5,
              margin: const EdgeInsets.only(bottom: 4),
              color: primary.withValues(alpha: 0.35),
            ),
        ],
      ),
    );
  }
}
