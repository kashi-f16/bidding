import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import '../services/user_service.dart';
import '../models/app_user.dart';
import 'auth_viewmodel.dart';

// User Service Provider
final userServiceProvider = Provider<UserService>((ref) => UserService());

// Stream provider for current user data (real-time updates)
final userDataStreamProvider = StreamProvider<AppUser?>((ref) {
  final authService = ref.watch(authServiceProvider);
  final userService = ref.watch(userServiceProvider);
  final user = authService.currentUser;

  if (user == null) return Stream.value(null);

  return userService.getUserDataStream(user.uid);
});

// User ViewModel for profile operations
class UserViewModel {
  final UserService _userService;
  final String _userId;

  UserViewModel(this._userService, this._userId);

  /// Update user profile
  Future<void> updateProfile({required String name, String? phone}) async {
    await _userService.updateProfile(userId: _userId, name: name, phone: phone);
  }

  /// Upload profile picture
  Future<String> uploadProfilePicture(Uint8List imageBytes) async {
    return await _userService.uploadProfilePicture(
      userId: _userId,
      imageBytes: imageBytes,
    );
  }

  /// Delete profile picture
  Future<void> deleteProfilePicture() async {
    await _userService.deleteProfilePicture(_userId);
  }

  /// Change password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _userService.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  /// Delete user account
  Future<void> deleteAccount() async {
    await _userService.deleteUserAccount(_userId);
  }
}

// Provider for UserViewModel
final userViewModelProvider = Provider<UserViewModel?>((ref) {
  final userService = ref.watch(userServiceProvider);
  final authService = ref.watch(authServiceProvider);
  final userId = authService.currentUser?.uid;
  if (userId == null) return null;
  return UserViewModel(userService, userId);
});
