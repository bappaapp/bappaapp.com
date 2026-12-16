// Google's own sign-in button on the web; nothing elsewhere, where the app
// draws its own button and calls GoogleSignIn.authenticate.
export 'google_button_stub.dart'
    if (dart.library.js_interop) 'google_button_web.dart';
