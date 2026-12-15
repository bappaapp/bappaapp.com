import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';

/// Tap anywhere to count one jap. A mala is 108; each finished mala gives a
/// stronger vibration (FR-3.3).
class JapScreen extends StatelessWidget {
  const JapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final jap = app.jap;
    return Scaffold(
      appBar: AppBar(
        title: Text(app.t('nav.jap')),
        actions: [
          TextButton(
            onPressed: jap.resetToday,
            child: Text(app.t('jap.reset')),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: jap,
        builder: (context, _) => InkWell(
          key: const Key('jap-tap-area'),
          onTap: () {
            jap.increment();
            jap.beadInMala == 0
                ? HapticFeedback.heavyImpact()
                : HapticFeedback.selectionClick();
          },
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 220,
                  height: 220,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: jap.beadInMala / JapCounter.malaSize,
                        strokeWidth: 10,
                      ),
                      Center(
                        child: Text(
                          '${jap.beadInMala}',
                          style: Theme.of(context).textTheme.displayLarge,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  app.t('jap.malas', count: jap.malas),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(app.t('jap.today', count: jap.today)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
