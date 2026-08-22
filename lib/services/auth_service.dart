import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notification_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _webClientId =
      '53564857095-4kbpet2je09u9bu0pvdhitk54mh2flkt.apps.googleusercontent.com';
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: <String>['email'],
    clientId: kIsWeb ? _webClientId : null,
  );
  static const Duration _authTimeout = Duration(seconds: 15);
  static const Duration _writeTimeout = Duration(seconds: 10);
  static const String _allowedDomain = '@iiitm.ac.in';

  // Stream to listen to auth state changes
  Stream<User?> get userStream => _auth.userChanges();

  // Sign Up
  Future<AuthResult> signUp(
    String email,
    String password,
    String name, {
    required String gender,
  }) async {
    try {
      UserCredential result = await _auth
          .createUserWithEmailAndPassword(email: email, password: password)
          .timeout(_authTimeout);
      User? user = result.user;

      if (user != null && (user.displayName ?? '').trim() != name) {
        await user.updateDisplayName(name);
      }

      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
      }

      // Create user doc in Firestore (don't block sign-up success)
      try {
        final sessionId = '${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(1000)}';
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('session_id', sessionId);

        await _db
            .collection('users')
            .doc(user!.uid)
            .set({
              'name': name,
              'email': email,
              'avatarUrl': '',
              'isAdmin': false,
              'gender': gender.trim().toLowerCase() == 'male'
                  ? 'male'
                  : 'female',
              'joinedAt': FieldValue.serverTimestamp(),
              'sessionId': sessionId,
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

  Future<AuthResult> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn().timeout(_authTimeout);
      if (googleUser == null) {
        return const AuthResult(error: 'Google sign-in cancelled.');
      }

      if (!_isAllowedDomain(googleUser.email)) {
        await _googleSignIn.signOut();
        return const AuthResult(error: 'Please use your @iiitm.ac.in email.');
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final result = await _auth
          .signInWithCredential(credential)
          .timeout(_authTimeout);
      final user = result.user;
      if (user == null) {
        return const AuthResult(error: 'Google sign-in failed.');
      }

      await _ensureUserDocument(
        user,
        fallbackEmail: googleUser.email,
        fallbackName: googleUser.displayName,
        fallbackAvatarUrl: googleUser.photoUrl,
        fallbackGender: 'male',
      );

      await _updateSession(user.uid);

      return AuthResult(user: user);
    } on FirebaseAuthException catch (e) {
      return AuthResult(error: _mapAuthError(e.code));
    } on TimeoutException {
      return const AuthResult(error: 'Request timed out. Try again.');
    } catch (e) {
      return AuthResult(error: 'Google sign-in failed: $e');
    }
  }

  // Sign In
  Future<AuthResult> signIn(String email, String password) async {
    try {
      UserCredential result = await _auth
          .signInWithEmailAndPassword(email: email, password: password)
          .timeout(_authTimeout);
          
      if (result.user != null && !result.user!.emailVerified) {
        await _auth.signOut();
        return const AuthResult(error: 'Verify your email first');
      }

      if (result.user != null) {
        await _updateSession(result.user!.uid);
      }
      
      return AuthResult(user: result.user);
    } on FirebaseAuthException catch (e) {
      return AuthResult(error: _mapAuthError(e.code));
    } on TimeoutException {
      return const AuthResult(error: 'Request timed out. Try again.');
    } catch (e) {
      return AuthResult(error: 'Login failed: $e');
    }
  }

  // Send Password Reset Email
  Future<AuthResult> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email).timeout(_authTimeout);
      return const AuthResult(user: null);
    } on FirebaseAuthException catch (e) {
      return AuthResult(error: _mapAuthError(e.code));
    } on TimeoutException {
      return const AuthResult(error: 'Request timed out. Try again.');
    } catch (e) {
      return AuthResult(error: 'Password reset failed: $e');
    }
  }

  Future<void> _updateSession(String uid) async {
    final sessionId = '${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(1000)}';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session_id', sessionId);
    await _db.collection('users').doc(uid).update({
      'sessionId': sessionId,
    }).timeout(_writeTimeout);
  }

  // Sign Out
  Future<void> signOut() async {
    await NotificationService.instance.signOut();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('session_id');
    } catch (_) {}
    await _auth.signOut();
    await _googleSignIn.signOut();
  }

  Future<void> _ensureUserDocument(
    User user, {
    String? fallbackEmail,
    String? fallbackName,
    String? fallbackAvatarUrl,
    String? fallbackGender,
  }) async {
    final userRef = _db.collection('users').doc(user.uid);
    try {
      final doc = await userRef.get().timeout(_writeTimeout);
      if (doc.exists) {
        return;
      }

      await userRef
          .set({
            'name': _resolveDisplayName(user.displayName, fallbackName),
            'email': user.email ?? fallbackEmail ?? '',
            'avatarUrl': user.photoURL ?? fallbackAvatarUrl ?? '',
            'isAdmin': false,
            'gender': fallbackGender ?? 'male',
            'joinedAt': FieldValue.serverTimestamp(),
          })
          .timeout(_writeTimeout);
    } on TimeoutException {
      return;
    } catch (_) {
      return;
    }
  }

  String _resolveDisplayName(String? name, String? fallbackName) {
    final resolved = (name ?? fallbackName ?? '').trim();
    if (resolved.isNotEmpty) {
      return resolved;
    }
    return 'Student';
  }

  bool _isAllowedDomain(String email) {
    return email.toLowerCase().endsWith(_allowedDomain);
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
      case 'account-exists-with-different-credential':
        return 'This email is linked to another sign-in method.';
      case 'credential-already-in-use':
        return 'This Google account is already linked to another user.';
      case 'popup-closed-by-user':
        return 'Google sign-in cancelled.';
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
