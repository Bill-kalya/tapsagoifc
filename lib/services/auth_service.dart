import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Keep in sync with isAdmin() in firestore.rules.
  static const String adminEmail = "kareithi1@sfa.com";

  Stream<User?> get user => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  bool get isAdmin => currentUser?.email?.toLowerCase() == adminEmail;

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> signUp(String email, String password) =>
      _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> signOut() => _auth.signOut();

  /// Turns Firebase error codes into a sentence that says what to do next.
  static String describe(Object error) {
    if (error is! FirebaseAuthException) return 'Something went wrong. Try again.';
    switch (error.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'That email and password don\'t match an account. Check them, or create an account.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Sign in instead.';
      case 'invalid-email':
        return 'That doesn\'t look like an email address.';
      case 'weak-password':
        return 'Use a password with at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a minute, then try again.';
      case 'network-request-failed':
        return 'No connection. Check your internet and try again.';
      default:
        return error.message ?? 'Something went wrong. Try again.';
    }
  }
}
