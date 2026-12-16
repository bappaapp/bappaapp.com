import 'dart:async';

import 'package:bappa_mobile/src/ui/backdrop.dart';

/// Runs before every test file: the page backdrop holds still, so
/// pumpAndSettle can settle.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AuroraBackdrop.drifts = false;
  await testMain();
}
