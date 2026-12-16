import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// The iOS OAuth client (Google Cloud console > Credentials). Client IDs are
/// public; ios/Runner/Info.plist carries it too, with its URL scheme.
const _iosClientId =
    '119437797362-ap9npoc2qs34529veku2r12hjggtiinb.apps.googleusercontent.com';

/// Google Sign-In, started once with the web client ID the backend gives.
/// The phone apps ask for ID tokens for that same web client (serverClientId),
/// so the backend checks every token against one ID.
class GoogleAuth {
  static Future<void>? _ready;

  static Future<void> ensureReady(String webClientId) =>
      _ready ??= GoogleSignIn.instance.initialize(
        clientId: kIsWeb
            ? webClientId
            : (defaultTargetPlatform == TargetPlatform.iOS
                  ? _iosClientId
                  : null),
        serverClientId: kIsWeb ? null : webClientId,
      );

  /// Whether the app draws its own button (Android, iOS). On the web only
  /// Google's rendered button can start a sign-in.
  static bool get canAuthenticate =>
      GoogleSignIn.instance.supportsAuthenticate();

  /// The ID tokens of accounts that sign in, from any button.
  static Stream<String> idTokens() => GoogleSignIn.instance.authenticationEvents
      .where((e) => e is GoogleSignInAuthenticationEventSignIn)
      .map(
        (e) =>
            (e as GoogleSignInAuthenticationEventSignIn)
                .user
                .authentication
                .idToken ??
            '',
      )
      .where((t) => t.isNotEmpty);

  static Future<void> authenticate() => GoogleSignIn.instance.authenticate();

  /// Forgets the Google account on this device, so the next login asks again.
  static Future<void> signOut() async {
    if (_ready == null) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
