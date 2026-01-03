// Stub for firebase_options.dart so the app compiles until the developer
// runs `flutterfire configure` to generate the real file.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  // When the real generated file is present this will return a
  // non-null `FirebaseOptions` instance for the current platform.
  // For local development without a generated file it stays null.
  static FirebaseOptions? get currentPlatform => null;
}
