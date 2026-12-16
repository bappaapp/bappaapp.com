// Google's sign-in button on the web (the admin panel runs there); nothing
// in tests, which run on the Dart VM.
export 'google_button_stub.dart'
    if (dart.library.js_interop) 'google_button_web.dart';
