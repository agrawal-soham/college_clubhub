import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import '../providers/theme_provider.dart';
import '../utils/theme.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../services/guest_service.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final AuthService _authService = AuthService();

  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar('Please fill in all fields.');
      return;
    }

    if (!email.endsWith('@iiitm.ac.in')) {
      _showSnackBar('Please use your @iiitm.ac.in email.', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final result = await _authService.signIn(email, password);
    if (!mounted) {
      return;
    }

    setState(() => _isLoading = false);
    if (!result.isSuccess) {
      _showSnackBar(result.error ?? 'Login failed.', isError: true);
      return;
    }
    await _applyStoredGender(result.user);
  }

  Future<void> _applyStoredGender(User? user) async {
    if (user == null || !mounted) {
      return;
    }
    try {
      final firestore = FirestoreService();
      final existing = await firestore.getUser(user.uid);
      final existingGender = existing?.gender.trim().toLowerCase() ?? '';
      final resolvedGender = existingGender.isEmpty
          ? 'male'
          : existingGender == 'female'
              ? 'female'
              : 'male';
      await context.read<ThemeController>().setGender(
        resolvedGender,
        persist: false,
      );
      await firestore.saveUser(
        UserModel(
          uid: user.uid,
          name: existing?.name ?? user.displayName ?? 'Student',
          email: existing?.email ?? user.email ?? '',
          avatarUrl: existing?.avatarUrl ?? user.photoURL ?? '',
          isAdmin: existing?.isAdmin ?? false,
          gender: resolvedGender,
        ),
      );
    } catch (_) {
      await context.read<ThemeController>().setGender('male', persist: false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? const Color(0xFF8B1A1A)
            : const Color(0xFF1F1F1F),
      ),
    );
  }

  Future<void> _showForgotPasswordDialog() async {
    final TextEditingController resetEmailController =
        TextEditingController(text: _emailController.text);
    bool isResetting = false;

    showDialog(
      context: context,
      builder: (context) {
        final t = context.appTokens;
        final isLight = context.isLightMode;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: isLight ? t.surface : const Color(0xFF161616),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                  color: isLight
                      ? t.border
                      : const Color(0xFFD4A017).withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lock_reset_outlined,
                          color: t.accent,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Reset Password',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isLight ? t.primaryText : Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Enter your registered @iiitm.ac.in email, and we will send you a password reset link.',
                      style: TextStyle(
                        fontSize: 13,
                        color: isLight
                            ? t.secondaryText
                            : Colors.white.withOpacity(0.6),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      decoration: BoxDecoration(
                        color: isLight ? t.subtle : const Color(0xFF2A2A2A),
                        borderRadius: BorderRadius.circular(30),
                        border: isLight
                            ? Border.all(color: t.border, width: 0.5)
                            : null,
                      ),
                      child: TextField(
                        controller: resetEmailController,
                        keyboardType: TextInputType.emailAddress,
                        style: TextStyle(
                          color: isLight ? t.primaryText : Colors.white,
                          fontSize: 13,
                        ),
                        decoration: InputDecoration(
                          hintText: 'EMAIL',
                          hintStyle: TextStyle(
                            color: isLight
                                ? t.secondaryText
                                : Colors.white.withOpacity(0.35),
                            fontSize: 12,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w600,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: isResetting
                              ? null
                              : () => Navigator.pop(context),
                          child: Text(
                            'CANCEL',
                            style: TextStyle(
                              color: isLight
                                  ? t.secondaryText
                                  : Colors.white.withOpacity(0.5),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: isResetting
                              ? null
                              : () async {
                                  final email = resetEmailController.text.trim();
                                  if (email.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Please enter your email.'),
                                        backgroundColor: Color(0xFF8B1A1A),
                                      ),
                                    );
                                    return;
                                  }
                                  if (!email.endsWith('@iiitm.ac.in')) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Please use your @iiitm.ac.in email.'),
                                        backgroundColor: Color(0xFF8B1A1A),
                                      ),
                                    );
                                    return;
                                  }

                                  setDialogState(() => isResetting = true);
                                  final result = await _authService
                                      .sendPasswordResetEmail(email);
                                  
                                  if (!context.mounted) return;
                                  setDialogState(() => isResetting = false);

                                  if (result.error != null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(result.error!),
                                        backgroundColor: const Color(0xFF8B1A1A),
                                      ),
                                    );
                                  } else {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Password reset link sent! Check your inbox.'),
                                        backgroundColor: Color(0xFF1F1F1F),
                                      ),
                                    );
                                  }
                                },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFFB8860B),
                                  Color(0xFFD4A017),
                                  Color(0xFFFFD700),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: isResetting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.black,
                                    ),
                                  )
                                : const Text(
                                    'SEND LINK',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Scaffold(
      backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: isLight
            ? null
            : const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0A0A0A), Color(0xFF111111), Color(0xFF0D0505)],
                ),
              ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              Image.asset('assets/logo.png', height: 200),
              const SizedBox(height: 8),
              Text(
                'Your Campus Connection',
                style: TextStyle(
                  fontSize: 20,
                  fontStyle: FontStyle.italic,
                  color: isLight ? t.secondaryText : Colors.white.withOpacity(0.55),
                  letterSpacing: 1,
                ),
              ),
              const Spacer(flex: 1),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  children: [
                    _buildInput(
                      controller: _emailController,
                      hintText: 'EMAIL',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 14),
                    _buildInput(
                      controller: _passwordController,
                      hintText: 'PASSWORD',
                      obscureText: _obscurePassword,
                      suffix: GestureDetector(
                        onTap: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                        child: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: isLight ? t.secondaryText : Colors.white.withOpacity(0.3),
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: _showForgotPasswordDialog,
                        child: Text(
                          'Forgot Password?',
                          style: TextStyle(
                            fontSize: 13,
                            color: t.accent,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    GestureDetector(
                      onTap: _isLoading
                          ? null
                          : _handleLogin,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFB8860B),
                              Color(0xFFD4A017),
                              Color(0xFFFFD700),
                              Color(0xFFD4A017),
                              Color(0xFFB8860B),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Center(
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.black,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'LOGIN',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                    letterSpacing: 3,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(flex: 1),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Don't have an account? ",
                    style: TextStyle(
                      fontSize: 16,
                      color: isLight ? t.secondaryText : Colors.white.withOpacity(0.35),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RegisterScreen(),
                        ),
                      );
                    },
                    child: Text(
                      'Register',
                      style: TextStyle(
                        fontSize: 16,
                        color: t.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () {
                  context.read<GuestService>().enterAsGuest();
                },
                child: Text(
                  'Skip for now — Browse as Guest',
                  style: TextStyle(
                    fontSize: 14,
                    color: isLight ? t.secondaryText : Colors.white.withOpacity(0.55),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              const Spacer(flex: 1),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffix,
  }) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Container(
      decoration: BoxDecoration(
        color: isLight ? t.subtle : const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(30),
        border: isLight ? Border.all(color: t.border, width: 0.5) : null,
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        style: TextStyle(color: isLight ? t.primaryText : Colors.white, fontSize: 13),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(
            color: isLight ? t.secondaryText : Colors.white.withOpacity(0.35),
            fontSize: 12,
            letterSpacing: 2,
            fontWeight: FontWeight.w600,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 16,
          ),
          suffixIcon: suffix,
        ),
      ),
    );
  }
}
