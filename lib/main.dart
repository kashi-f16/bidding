import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'src/app.dart';
import 'src/dev/dev_flags.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fbauth;
import 'package:firebase_storage/firebase_storage.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  print('[MAIN] Starting app initialization...');
  try {
    // Initialize Firebase with platform-specific options
    print('[MAIN] Initializing Firebase...');
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('[MAIN] ✓ Firebase initialized successfully');
    print('[MAIN] Firebase apps count: ${Firebase.apps.length}');

    // If emulator mode is enabled, point Firebase clients to the local
    // emulator endpoints. This allows running the app locally without
    // a real Firebase project. Ensure the emulator is running on the
    // configured host/ports.
    if (kUseFirebaseEmulator) {
      print('[MAIN] Configuring Firebase Emulator...');
      // Configure emulators if available. Wrap each call to avoid
      // breaking when methods differ across SDK versions or platforms.
      try {
        FirebaseFirestore.instance.useFirestoreEmulator(
          kFirebaseEmulatorHost,
          kFirebaseFirestorePort,
        );
        print('[MAIN] ✓ Firestore emulator configured');
      } catch (e) {
        print('[MAIN] ✗ Firestore emulator config failed: $e');
      }
      try {
        // auth emulator API expects host and port
        fbauth.FirebaseAuth.instance.useAuthEmulator(
          kFirebaseEmulatorHost,
          kFirebaseAuthPort,
        );
        print('[MAIN] ✓ Auth emulator configured');
      } catch (e) {
        print('[MAIN] ✗ Auth emulator config failed: $e');
      }
      try {
        FirebaseStorage.instance.useStorageEmulator(
          kFirebaseEmulatorHost,
          kFirebaseStoragePort,
        );
        print('[MAIN] ✓ Storage emulator configured');
      } catch (e) {
        print('[MAIN] ✗ Storage emulator config failed: $e');
      }
    } else {
      print('[MAIN] Using production Firebase');
    }
  } catch (e) {
    print('[MAIN] ✗ Firebase initialization failed: $e');
  }

  print('[MAIN] Launching app...');
  runApp(const ProviderScope(child: App()));
}
