import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';
import '../providers/user_membership_provider.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/theme.dart';
import 'notification_center_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isSigningOut = false;
  String? _email;
  String _avatarUrl = '';
  bool _isAdmin = false;
  String _gender = 'male';
  bool _isProfileMissing = false;

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final user = _currentUser;

    if (user == null) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      return;
    }

    final fallbackName = (user.displayName ?? '').trim();
    final fallbackEmail = (user.email ?? '').trim();

    try {
      final profile = await _firestoreService.getUser(user.uid);
      if (!mounted) return;

      if (profile == null) {
        _isProfileMissing = true;
      }

      setState(() {
        _nameController.text = profile?.name.isNotEmpty == true
            ? profile!.name
            : fallbackName;
        _email = profile?.email.isNotEmpty == true
            ? profile!.email
            : fallbackEmail;
        _avatarUrl = profile?.avatarUrl ?? '';
        _isAdmin = profile?.isAdmin ?? false;
        _gender = profile?.gender ?? 'male';
        _isLoading = false;
      });
      if (mounted) {
        context.read<ThemeController>().setGender(_gender, persist: false);
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _nameController.text = fallbackName;
        _email = fallbackEmail;
        _gender = 'male';
        _isLoading = false;
        _isProfileMissing = true;
      });
    }
  }

  Future<void> _saveProfile() async {
    final user = _currentUser;
    final name = _nameController.text.trim();

    if (user == null) {
      _showSnackBar('No logged-in user found.', isError: true);
      return;
    }

    if (name.isEmpty) {
      _showSnackBar('Please enter your name.', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final email = (_email ?? user.email ?? '').trim();
      final profile = UserModel(
        uid: user.uid,
        name: name,
        email: email,
        avatarUrl: _avatarUrl,
        isAdmin: _isAdmin,
        gender: _gender,
      );

      await _firestoreService.saveUser(profile, isCreate: _isProfileMissing);
      _isProfileMissing = false;
      await context.read<ThemeController>().setGender(_gender);

      if ((user.displayName ?? '').trim() != name) {
        await user.updateDisplayName(name);
      }

      if (!mounted) return;

      setState(() => _email = email);
      _showSnackBar('Profile updated.');
    } catch (_) {
      _showSnackBar('Failed to save profile.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _signOut() async {
    setState(() => _isSigningOut = true);

    try {
      await _authService.signOut();
    } catch (_) {
      _showSnackBar('Failed to sign out.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;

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
    final t = context.appTokens;
    final isLight = context.isLightMode;
    final memberships = context.watch<UserMembershipProvider>();
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: isLight ? t.accent : const Color(0xFFD4A017),
        ),
      );
    }

    final user = _currentUser;
    final email = (_email ?? user?.email ?? '').trim();
    final displayName = _nameController.text.trim();
    final avatarLetterSource = displayName.isNotEmpty ? displayName : email;
    final avatarLetter = avatarLetterSource.isEmpty
        ? '?'
        : avatarLetterSource[0].toUpperCase();

    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profile',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isLight ? t.primaryText : Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Keep your account details up to date.',
              style: TextStyle(
                fontSize: 13,
                color: isLight
                    ? t.secondaryText
                    : Colors.white.withOpacity(0.55),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isLight ? t.surface : const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isLight ? t.border : Colors.white.withOpacity(0.08),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isLight ? t.accent : const Color(0xFFD4A017),
                        width: 2,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: CircleAvatar(
                        backgroundColor: isLight
                            ? t.inputBackground
                            : const Color(0xFF111111),
                        child: Text(
                          avatarLetter,
                          style: TextStyle(
                            color: isLight ? t.primaryText : Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName.isEmpty ? 'Add your name' : displayName,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isLight ? t.primaryText : Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          email.isEmpty ? 'No email found' : email,
                          style: TextStyle(
                            fontSize: 13,
                            color: isLight
                                ? t.secondaryText
                                : Colors.white.withOpacity(0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Name',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isLight
                    ? t.secondaryText
                    : Colors.white.withOpacity(0.45),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: isLight ? t.inputBackground : const Color(0xFF1F1F1F),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isLight ? t.border : Colors.white.withOpacity(0.07),
                ),
              ),
              child: TextField(
                controller: _nameController,
                style: TextStyle(
                  color: isLight ? t.primaryText : Colors.white,
                  fontSize: 14,
                ),
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: 'Enter your full name',
                  hintStyle: TextStyle(
                    color: isLight
                        ? t.secondaryText
                        : Colors.white.withOpacity(0.25),
                    fontSize: 14,
                  ),
                  prefixIcon: Icon(
                    Icons.person_outline,
                    color: isLight
                        ? t.secondaryText
                        : Colors.white.withOpacity(0.35),
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                ),
                onChanged: (_) {
                  setState(() {});
                },
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Theme Profile',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isLight
                    ? t.secondaryText
                    : Colors.white.withOpacity(0.45),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: isLight ? t.inputBackground : const Color(0xFF1F1F1F),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isLight ? t.border : Colors.white.withOpacity(0.07),
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _gender,
                  isExpanded: true,
                  dropdownColor: isLight ? t.surface : const Color(0xFF1F1F1F),
                  style: TextStyle(
                    color: isLight ? t.primaryText : Colors.white,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  items: const [
                    DropdownMenuItem(value: 'female', child: Text('Female')),
                    DropdownMenuItem(value: 'male', child: Text('Male')),
                  ],
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() => _gender = value);
                  },
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Email',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isLight
                    ? t.secondaryText
                    : Colors.white.withOpacity(0.45),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: isLight ? t.inputBackground : const Color(0xFF161616),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isLight ? t.border : Colors.white.withOpacity(0.05),
                ),
              ),
              child: Text(
                email.isEmpty ? 'No email found' : email,
                style: TextStyle(
                  fontSize: 14,
                  color: isLight
                      ? t.primaryText
                      : Colors.white.withOpacity(0.75),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Notifications',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isLight
                    ? t.secondaryText
                    : Colors.white.withOpacity(0.45),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ChangeNotifierProvider<UserMembershipProvider>.value(
                          value: memberships,
                          child: const NotificationCenterScreen(),
                        ),
                  ),
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: isLight ? t.inputBackground : const Color(0xFF1F1F1F),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isLight ? t.border : Colors.white.withOpacity(0.07),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_none_outlined,
                      color: isLight ? t.accent : const Color(0xFFD4A017),
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'NOTIFICATIONS',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isLight ? t.primaryText : Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: isLight
                          ? t.secondaryText
                          : Colors.white.withOpacity(0.4),
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _isSaving ? null : _saveProfile,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: isLight ? t.accent : null,
                  gradient: isLight
                      ? null
                      : const LinearGradient(
                          colors: [
                            Color(0xFFB8860B),
                            Color(0xFFD4A017),
                            Color(0xFFFFD700),
                          ],
                        ),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Center(
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'SAVE PROFILE',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 2,
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _isSigningOut ? null : _signOut,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: isLight ? t.signOutButton : const Color(0xFF1F1F1F),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: isLight
                        ? t.signOutButton
                        : Colors.white.withOpacity(0.08),
                  ),
                ),
                child: Center(
                  child: _isSigningOut
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'SIGN OUT',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            letterSpacing: 1.5,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
