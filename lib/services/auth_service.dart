import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const Duration _authTimeout = Duration(seconds: 15);
  static const Duration _writeTimeout = Duration(seconds: 10);

  // Stream to listen to auth state changes
  Stream<User?> get userStream => _auth.authStateChanges();

  // Sign Up
  Future<AuthResult> signUp(String email, String password, String name) async {
    try {
      UserCredential result = await _auth
          .createUserWithEmailAndPassword(
            email: email,
            password: password,
          )
          .timeout(_authTimeout);
      User? user = result.user;

      // Create user doc in Firestore (don't block sign-up success)
      try {
        await _db
            .collection('users')
            .doc(user!.uid)
            .set({
              'name': name,
              'email': email,
              'avatarUrl': '',
              'isAdmin': false,
              'isExecutive': false,
              'joinedAt': FieldValue.serverTimestamp(),
            })
            .timeout(_writeTimeout);
        return AuthResult(user: user);
      } on TimeoutException {
        return AuthResult(
          user: user,
          error: 'Profile save timed out; account created.',
        );
      } catch (e) {
        return AuthResult(
          user: user,
          error: 'Profile save failed; account created.',
        );
      }
    } on FirebaseAuthException catch (e) {
      return AuthResult(error: _mapAuthError(e.code));
    } on TimeoutException {
      return const AuthResult(error: 'Request timed out. Try again.');
    } catch (e) {
      return AuthResult(error: 'Registration failed: $e');
    }
  }

  // Sign In
  Future<AuthResult> signIn(String email, String password) async {
    try {
      UserCredential result = await _auth
          .signInWithEmailAndPassword(
            email: email,
            password: password,
          )
          .timeout(_authTimeout);
      return AuthResult(user: result.user);
    } on FirebaseAuthException catch (e) {
      return AuthResult(error: _mapAuthError(e.code));
    } on TimeoutException {
      return const AuthResult(error: 'Request timed out. Try again.');
    } catch (e) {
      return AuthResult(error: 'Login failed: $e');
    }
  }

  // Sign Out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'weak-password':
        return 'Password is too weak.';
      case 'user-not-found':
        return 'No account found for this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'network-request-failed':
        return 'Network error. Check your connection.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is disabled.';
      default:
        return 'Auth error: $code';
    }
  }
}

class AuthResult {
  final User? user;
  final String? error;

  const AuthResult({this.user, this.error});

  bool get isSuccess => user != null && error == null;
  bool get hasUser => user != null;
}
