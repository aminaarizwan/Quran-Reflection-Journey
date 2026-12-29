import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../constants/app_constants.dart';
import 'firestore_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _firestoreService = FirestoreService();

  /// Tracks whether the current login session has been confirmed
  static bool sessionVerified = false;

  User? get currentUser => _auth.currentUser;

  /// Facilitator-only login: ALWAYS sends a verification email & logs the device in Firestore
  Future<User?> signInFacilitator({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanPassword = password.trim();

    if (cleanEmail != AppConstants.facilitatorEmail.toLowerCase()) {
      throw Exception('Access denied. Only the official Facilitator account can log in.');
    }

    if (cleanPassword != AppConstants.facilitatorAppPassword) {
      throw Exception('Invalid App Password. Please enter the QRJ Facilitator App Password.');
    }

    sessionVerified = false;

    UserCredential credential;
    try {
      credential = await _auth.signInWithEmailAndPassword(
        email: AppConstants.facilitatorEmail,
        password: AppConstants.facilitatorAppPassword,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        credential = await _auth.createUserWithEmailAndPassword(
          email: AppConstants.facilitatorEmail,
          password: AppConstants.facilitatorAppPassword,
        );
      } else {
        rethrow;
      }
    }

    final user = credential.user;
    if (user != null) {
      // Always send a verification email on every login attempt
      await user.sendEmailVerification();

      // Record this device login under users/{uid} in Cloud Firestore
      _firestoreService.recordDeviceLogin(
        platform: kIsWeb ? 'Web Browser' : 'Mobile Device',
      );
    }

    return user;
  }

  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.sendEmailVerification();
    }
  }

  Future<bool> checkEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    final verified = _auth.currentUser?.emailVerified ?? false;
    if (verified) {
      sessionVerified = true;
    }
    return verified;
  }

  Future<void> signOut() async {
    sessionVerified = false;
    await _auth.signOut();
  }
}