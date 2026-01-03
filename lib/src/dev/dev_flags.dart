// Development flags used while running locally without a Firebase project.
// Set to true to show seeded sample auctions and bids so the UI is useful
// for demos and manual testing without needing a backend.

/// If true, the app will use the in-memory sample data store and avoid
/// calling out to Firebase. Set to `false` to use a real Firebase project
/// (recommended for production or integration testing).
const bool kUseSampleData = false;

/// Enable using the Firebase Emulator Suite instead of a real Firebase
/// project for local development. When enabled, `main.dart` will configure
/// the Firestore/Auth/Storage instances to point to the configured emulator
/// host and ports. You must run the Firebase Emulator Suite locally for this
/// option to work.
const bool kUseFirebaseEmulator = false;

/// Emulator network settings (sensible defaults for local dev)
const String kFirebaseEmulatorHost = 'localhost';
const int kFirebaseAuthPort = 9099;
const int kFirebaseFirestorePort = 8080;
const int kFirebaseStoragePort = 9199;
