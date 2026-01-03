import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Get current user stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Sign up with email and password
  Future<AppUser?> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        final appUser = AppUser(
          id: user.uid,
          name: name,
          email: email,
          createdAt: DateTime.now(),
        );

        // Save user to Firestore
        await _firestore
            .collection('users')
            .doc(user.uid)
            .set(appUser.toJson());
        return appUser;
      }
      return null;
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  // Sign in with email and password
  Future<AppUser?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      print('[AuthService] Attempting sign in for: $email');
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      print(
        '[AuthService] Sign in successful, user: ${userCredential.user?.uid}',
      );
      final user = userCredential.user;
      if (user != null) {
        print('[AuthService] Fetching user data from Firestore...');
        // Get user data from Firestore
        final doc = await _firestore.collection('users').doc(user.uid).get();
        if (doc.exists) {
          print('[AuthService] User data found in Firestore');
          return AppUser.fromFirestore(doc);
        } else {
          print(
            '[AuthService] WARNING: User authenticated but no Firestore document found',
          );
        }
      }
      return null;
    } catch (e, stackTrace) {
      print('[AuthService ERROR] Sign in failed: $e');
      print('[AuthService ERROR] Stack trace: $stackTrace');
      throw _handleAuthError(e);
    }
  }

  // Sign in with Google
  Future<AppUser?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user != null) {
        // Check if user exists in Firestore
        final doc = await _firestore.collection('users').doc(user.uid).get();

        if (doc.exists) {
          return AppUser.fromFirestore(doc);
        } else {
          // Create new user
          final appUser = AppUser(
            id: user.uid,
            name: user.displayName ?? 'User',
            email: user.email ?? '',
            photoUrl: user.photoURL,
            createdAt: DateTime.now(),
          );

          await _firestore
              .collection('users')
              .doc(user.uid)
              .set(appUser.toJson());
          return appUser;
        }
      }
      return null;
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      // Sign out from Google first
      await _googleSignIn.signOut();
      // Then sign out from Firebase Auth
      await _auth.signOut();
      // Small delay to ensure state propagates
      await Future.delayed(const Duration(milliseconds: 100));
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  // Get user data
  Future<AppUser?> getUserData(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return AppUser.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    required String userId,
    String? name,
    String? photoUrl,
    String? bio,
    String? phone,
  }) async {
    try {
      final updates = <String, dynamic>{'updatedAt': DateTime.now()};
      if (name != null) updates['name'] = name;
      if (photoUrl != null) updates['photoUrl'] = photoUrl;
      if (bio != null) updates['bio'] = bio;
      if (phone != null) updates['phone'] = phone;

      await _firestore.collection('users').doc(userId).update(updates);
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  // Change password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) {
        throw 'No user logged in';
      }

      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      throw _handleAuthError(e);
    }
  }

  // Handle Firebase Auth errors
  String _handleAuthError(dynamic error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
          return 'No user found with this email.';
        case 'wrong-password':
          return 'Wrong password provided.';
        case 'email-already-in-use':
          return 'An account already exists with this email.';
        case 'weak-password':
          return 'Password is too weak.';
        case 'invalid-email':
          return 'Invalid email address.';
        case 'operation-not-allowed':
          return 'Operation not allowed.';
        case 'user-disabled':
          return 'This user has been disabled.';
        default:
          return 'Authentication error: ${error.message}';
      }
    }
    return 'An unexpected error occurred.';
  }

  Future<void> deleteAccount() async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'No user logged in';
      final userId = user.uid;
      final batch = _firestore.batch();

      // Find auctions where user has highest bid
      final auctionsWithUserBid = await _firestore
          .collection('auctions')
          .where('highestBidUser', isEqualTo: userId)
          .get();

      // Delete all user's bids
      final bidsSnapshot = await _firestore
          .collection('bids')
          .where('userId', isEqualTo: userId)
          .get();
      for (final doc in bidsSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Update auctions with next highest bid
      for (final auctionDoc in auctionsWithUserBid.docs) {
        final auctionId = auctionDoc.id;
        final remainingBids = await _firestore
            .collection('bids')
            .where('auctionId', isEqualTo: auctionId)
            .where('userId', isNotEqualTo: userId)
            .get();

        if (remainingBids.docs.isNotEmpty) {
          double highestAmount = 0;
          String? highestBidUserId;
          for (final bidDoc in remainingBids.docs) {
            final bidData = bidDoc.data();
            final amount = (bidData['amount'] as num).toDouble();
            if (amount > highestAmount) {
              highestAmount = amount;
              highestBidUserId = bidData['userId'] as String;
            }
          }
          if (highestBidUserId != null) {
            batch.update(_firestore.collection('auctions').doc(auctionId), {
              'highestBid': highestAmount,
              'highestBidUser': highestBidUserId,
              'bidCount': remainingBids.docs.length,
            });
          }
        } else {
          final auctionData = auctionDoc.data();
          batch.update(_firestore.collection('auctions').doc(auctionId), {
            'highestBid': auctionData['startingPrice'],
            'highestBidUser': null,
            'bidCount': 0,
          });
        }
      }

      // Delete user's notifications
      final notificationsSnapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .get();
      for (final doc in notificationsSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete user's auctions and their bids
      final auctionsSnapshot = await _firestore
          .collection('auctions')
          .where('createdBy', isEqualTo: userId)
          .get();
      for (final doc in auctionsSnapshot.docs) {
        // Delete all bids on this auction
        final auctionBids = await _firestore
            .collection('bids')
            .where('auctionId', isEqualTo: doc.id)
            .get();
        for (final bidDoc in auctionBids.docs) {
          batch.delete(bidDoc.reference);
        }
        // Delete the auction
        batch.delete(doc.reference);
      }

      // Delete user document
      batch.delete(_firestore.collection('users').doc(userId));
      await batch.commit();

      // Sign out and delete account
      await _googleSignIn.signOut();
      await user.delete();
    } catch (e) {
      throw _handleAuthError(e);
    }
  }
}
