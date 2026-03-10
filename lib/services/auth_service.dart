import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';

class AuthService {
  FirebaseAuth? get _auth =>
      Firebase.apps.isEmpty ? null : FirebaseAuth.instance;

  FirebaseFirestore? get _db =>
      Firebase.apps.isEmpty ? null : FirebaseFirestore.instance;

  // Stream to listen to auth state changes
  Stream<User?> get userStream =>
      _auth?.authStateChanges() ?? const Stream<User?>.empty();

  UserModel? get currentUser {
    final user = _auth?.currentUser;
    if (user == null) {
      return null;
    }

    return UserModel(
      uid: user.uid,
      name: user.displayName ?? _nameFromEmail(user.email ?? ''),
      email: user.email ?? '',
      avatarUrl: user.photoURL ?? '',
    );
  }

  // Sign Up
  Future<User?> signUp(String email, String password, String name) async {
    final auth = _auth;
    final db = _db;
    if (auth == null || db == null) {
      return null;
    }

    try {
      final UserCredential result = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? user = result.user;
      await user?.updateDisplayName(name);
      await user?.reload();
      user = auth.currentUser;

      // Create user doc in Firestore
      await db.collection('users').doc(user!.uid).set({
        'name': name,
        'email': email,
        'avatarUrl': user.photoURL ?? '',
        'joinedAt': FieldValue.serverTimestamp(),
      });

      return user;
    } catch (e) {
      debugPrint('SignUp Error: $e');
      return null;
    }
  }

  // Sign In
  Future<User?> signIn(String email, String password) async {
    final auth = _auth;
    if (auth == null) {
      return null;
    }

    try {
      final UserCredential result = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result.user;
    } catch (e) {
      debugPrint('SignIn Error: $e');
      return null;
    }
  }

  // Sign Out
  Future<void> signOut() async {
    final auth = _auth;
    if (auth == null) {
      return;
    }

    await auth.signOut();
  }

  String _nameFromEmail(String email) {
    final prefix = email.split('@').first.trim();
    if (prefix.isEmpty) {
      return 'Student';
    }

    return prefix
        .split(RegExp(r'[._-]+'))
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }
}
