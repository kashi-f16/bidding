import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../models/app_user.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final userServiceProvider = Provider<UserService>((ref) => UserService());

final firebaseAuthStreamProvider = StreamProvider<fb.User?>((ref) {
  final service = ref.watch(authServiceProvider);
  return service.authStateChanges;
});

// Provider to get current user's AppUser data from Firestore with real-time updates
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  final authService = ref.watch(authServiceProvider);
  final userService = ref.watch(userServiceProvider);
  final user = authService.currentUser;

  if (user == null) {
    return Stream.value(null);
  }

  // Use real-time stream from Firestore
  return userService.getUserDataStream(user.uid);
});

class AuthViewModel {
  final AuthService _service;

  AuthViewModel(this._service);

  Future<void> signIn(String email, String password) async {
    await _service.signIn(email: email, password: password);
  }

  Future<void> register(String email, String password, String name) async {
    await _service.signUp(email: email, password: password, name: name);
  }

  Future<void> signOut() async => await _service.signOut();

  Future<void> signInWithGoogle() async {
    await _service.signInWithGoogle();
  }
}

final authViewModelProvider = Provider<AuthViewModel>(
  (ref) => AuthViewModel(ref.watch(authServiceProvider)),
);
