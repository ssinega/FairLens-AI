import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  String? get currentUserId {
    final user = _auth.currentUser;
    if (user == null || user.uid.isEmpty) return null;
    return user.uid;
  }

  // Call this once on app startup to handle returning redirect
  Future<UserCredential?> getRedirectResult() async {
    if (!kIsWeb) return null;
    try {
      final result = await _auth.getRedirectResult();
      if (result.user != null) {
        await _createOrUpdateUserProfile(result.user!);
        return result;
      }
    } catch (_) {}
    return null;
  }

  Future<UserCredential?> signInWithGoogle() async {
    if (kIsWeb) {
      // Web: use signInWithRedirect — most reliable, works in all browsers
      // (popup can be blocked; redirect always works)
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..addScope('profile');
      await _auth.signInWithRedirect(provider);
      // Page will redirect and come back; getRedirectResult() handles the result
      return null;
    } else {
      // Mobile: use google_sign_in package
      try {
        final googleSignIn = GoogleSignIn();
        final googleUser = await googleSignIn.signIn();
        if (googleUser == null) return null;

        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        final userCred = await _auth.signInWithCredential(credential);
        await _createOrUpdateUserProfile(userCred.user!);
        return userCred;
      } catch (e) {
        rethrow;
      }
    }
  }

  Future<void> _createOrUpdateUserProfile(User user) async {
    if (user.uid.isEmpty) return;
    await _db.collection(AppConstants.colUsers).doc(user.uid).set({
      'email':       user.email ?? '',
      'displayName': user.displayName ?? '',
      'photoUrl':    user.photoURL ?? '',
      'createdAt':   FieldValue.serverTimestamp(),
      'auditCount':  0,
      'plan':        'free',
    }, SetOptions(merge: true));
  }

  Future<void> signOut() async {
    if (!kIsWeb) {
      await GoogleSignIn().signOut();
    }
    await _auth.signOut();
  }
}
