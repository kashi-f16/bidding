import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Get current user's data from Firestore
  Future<AppUser?> getUserData(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (!doc.exists) return null;
      return AppUser.fromFirestore(doc);
    } catch (e) {
      throw 'Error fetching user data: $e';
    }
  }

  /// Stream user data in real-time
  Stream<AppUser?> getUserDataStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .snapshots()
        .map((doc) => doc.exists ? AppUser.fromFirestore(doc) : null);
  }

  /// Update user profile (name, phone)
  Future<void> updateProfile({
    required String userId,
    required String name,
    String? phone,
  }) async {
    try {
      if (name.trim().isEmpty) {
        throw 'Name cannot be empty';
      }

      await _firestore.collection('users').doc(userId).update({
        'name': name.trim(),
        'phone': phone?.trim(),
        'updatedAt': DateTime.now(),
      });
    } catch (e) {
      throw 'Error updating profile: $e';
    }
  }

  /// Upload profile picture to Firebase Storage and update Firestore
  Future<String> uploadProfilePicture({
    required String userId,
    required Uint8List imageBytes,
  }) async {
    try {
      // Compress image
      final compressed = await _compressImage(imageBytes);

      // Upload to Firebase Storage
      final storageRef = _storage.ref().child('profile_pictures/$userId.jpg');
      final uploadTask = await storageRef.putData(
        compressed,
        SettableMetadata(contentType: 'image/jpeg'),
      );

      // Get download URL
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      // Update Firestore
      await _firestore.collection('users').doc(userId).update({
        'photoUrl': downloadUrl,
        'updatedAt': DateTime.now(),
      });

      return downloadUrl;
    } catch (e) {
      throw 'Error uploading profile picture: $e';
    }
  }

  /// Compress image to reduce file size
  Future<Uint8List> _compressImage(Uint8List imageBytes) async {
    return await compute(_compressImageIsolate, imageBytes);
  }

  static Uint8List _compressImageIsolate(Uint8List imageBytes) {
    // Decode image
    img.Image? image = img.decodeImage(imageBytes);
    if (image == null) return imageBytes;

    // Resize if too large (max 800px width)
    if (image.width > 800) {
      image = img.copyResize(image, width: 800);
    }

    // Encode as JPEG with 85% quality
    return Uint8List.fromList(img.encodeJpg(image, quality: 85));
  }

  /// Delete profile picture from Storage and Firestore
  Future<void> deleteProfilePicture(String userId) async {
    try {
      // Delete from Storage
      try {
        final storageRef = _storage.ref().child('profile_pictures/$userId.jpg');
        await storageRef.delete();
      } catch (e) {
        // Ignore if file doesn't exist
      }

      // Update Firestore
      await _firestore.collection('users').doc(userId).update({
        'photoUrl': null,
        'updatedAt': DateTime.now(),
      });
    } catch (e) {
      throw 'Error deleting profile picture: $e';
    }
  }

  /// Change user password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'No user signed in';

      // Reauthenticate user
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);

      // Update password
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password') {
        throw 'Current password is incorrect';
      } else if (e.code == 'weak-password') {
        throw 'New password is too weak';
      } else {
        throw 'Error changing password: ${e.message}';
      }
    } catch (e) {
      throw 'Error changing password: $e';
    }
  }

  /// Delete user account completely
  Future<void> deleteUserAccount(String userId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'No user signed in';

      // Delete user data from Firestore
      await _firestore.collection('users').doc(userId).delete();

      // Delete profile picture from Storage
      try {
        final storageRef = _storage.ref().child('profile_pictures/$userId.jpg');
        await storageRef.delete();
      } catch (e) {
        // Ignore if file doesn't exist
      }

      // Delete all user's auctions
      final auctionsQuery = await _firestore
          .collection('auctions')
          .where('createdBy', isEqualTo: userId)
          .get();
      for (final doc in auctionsQuery.docs) {
        await doc.reference.delete();
      }

      // Delete all user's bids
      final bidsQuery = await _firestore
          .collection('bids')
          .where('userId', isEqualTo: userId)
          .get();
      for (final doc in bidsQuery.docs) {
        await doc.reference.delete();
      }

      // Delete all user's notifications
      final notificationsQuery = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .get();
      for (final doc in notificationsQuery.docs) {
        await doc.reference.delete();
      }

      // Finally, delete Firebase Auth user
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw 'Please sign in again before deleting your account';
      } else {
        throw 'Error deleting account: ${e.message}';
      }
    } catch (e) {
      throw 'Error deleting account: $e';
    }
  }
}
