import 'package:bappa_core/bappa_core.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../sections/sections.dart';
import 'async_view.dart';

/// Mandals in the user's region (FR-6.8).
// TODO(M6): mandal page, follow, receipts and ledger screens; creating a mandal needs login.
class MandalListScreen extends StatelessWidget {
  const MandalListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('mandal.list_title'))),
      body: AsyncView<List<Mandal>>(
        load: () => app.api.mandals(region: app.region, limit: 50),
        builder: (context, mandals) => mandals.isEmpty
            ? Center(child: Text(app.t('mandal.empty')))
            : ListView(
                children: [for (final m in mandals) MandalTile(mandal: m)],
              ),
      ),
    );
  }
}
