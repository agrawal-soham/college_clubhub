import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class ExecutiveLoginScreen extends StatefulWidget {
  const ExecutiveLoginScreen({super.key});

  @override
  State<ExecutiveLoginScreen> createState() => _ExecutiveLoginScreenState();
}

class _ExecutiveLoginScreenState extends State<ExecutiveLoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleExecutiveLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar('Please fill in all fields.', isError: true);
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

    if (!result.isSuccess || result.user == null) {
      setState(() => _isLoading = false);
      _showSnackBar(result.error ?? 'Login failed.', isError: true);
      return;
    }

    try {
      final profile = await _firestoreService.getUser(result.user!.uid);
      if (profile?.isExecutive != true) {
        await _authService.signOut();
        if (!mounted) {
          return;
        }
        setState(() => _isLoading = false);
        _showSnackBar(
          'This account does not have executive access.',
          isError: true,
        );
        return;
      }

      if (!mounted) {
        return;
      }

      setState(() => _isLoading = false);
      Navigator.pop(context);
    } catch (_) {
      await _authService.signOut();
      if (!mounted) {
        return;
      }
      setState(() => _isLoading = false);
      _showSnackBar('Could not verify executive access.', isError: true);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111111),
        foregroundColor: Colors.white,
        title: const Text('Executive Login'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: Column(
              children: [
                const Icon(
                  Icons.workspace_premium_outlined,
                  color: Color(0xFFD4A017),
                  size: 54,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Executive Access',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Use your executive account to create or delete clubs.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.55),
                  ),
                ),
                const SizedBox(height: 28),
                _buildInput(
                  controller: _emailController,
                  hintText: 'EXECUTIVE EMAIL',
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
                      color: Colors.white.withOpacity(0.3),
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleExecutiveLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD4A017),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : const Text(
                            'LOGIN AS EXECUTIVE',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String hintText,
    bool obscureText = false,
    Widget? suffix,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(30),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(
            color: Colors.white.withOpacity(0.35),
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
