import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/club_model.dart';
import '../models/requests/create_club_request.dart';
import '../providers/user_membership_provider.dart';
import '../services/firestore_service.dart';
import '../utils/theme.dart';

class ClubFormScreen extends StatefulWidget {
  const ClubFormScreen({super.key, this.existingClub});

  final Club? existingClub;

  bool get isEditMode => existingClub != null;

  @override
  State<ClubFormScreen> createState() => _ClubFormScreenState();
}

class _ClubFormScreenState extends State<ClubFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _taglineController = TextEditingController();
  final TextEditingController _foundedController = TextEditingController();
  final TextEditingController _facultyController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();

  bool _isSaving = false;
  String? _errorText;
  bool _didScheduleUnauthorizedPop = false;

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    final existingClub = widget.existingClub;
    _nameController.text = existingClub?.name ?? '';
    _categoryController.text = existingClub?.category ?? '';
    _descriptionController.text = existingClub?.description ?? '';
    _taglineController.text = existingClub?.tagline ?? '';
    _foundedController.text = existingClub?.founded ?? '';
    _facultyController.text = existingClub?.faculty ?? '';
    _locationController.text = existingClub?.location ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _descriptionController.dispose();
    _taglineController.dispose();
    _foundedController.dispose();
    _facultyController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final user = _currentUser;
    if (user == null) {
      setState(() => _errorText = 'You must be signed in to save a club.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final request = CreateClubRequest(
      name: _nameController.text.trim(),
      category: _categoryController.text.trim(),
      description: _descriptionController.text.trim(),
      tagline: _taglineController.text.trim(),
      founded: _foundedController.text.trim(),
      faculty: _facultyController.text.trim(),
      location: _locationController.text.trim(),
    );

    try {
      if (widget.isEditMode) {
        await _firestoreService.updateClub(
          actorUid: user.uid,
          clubId: widget.existingClub!.id,
          request: request,
        );
      } else {
        await _firestoreService.createClub(
          actorUid: user.uid,
          request: request,
        );
      }

      if (!mounted) {
        return;
      }

      Navigator.pop(context, widget.isEditMode ? 'updated' : 'created');
    } catch (_) {
      setState(() {
        _errorText = widget.isEditMode
            ? 'Could not update the club.'
            : 'Could not create the club.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    final memberships = context.watch<UserMembershipProvider>();
    final isAllowed = widget.isEditMode
        ? memberships.isAppAdmin
        : memberships.isAppAdmin;

    if (memberships.isLoading && !memberships.hasLoaded) {
      return Scaffold(
        backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
        body: Center(
          child: CircularProgressIndicator(
            color: isLight ? t.accent : const Color(0xFFD4A017),
          ),
        ),
      );
    }

    if (!isAllowed) {
      if (!_didScheduleUnauthorizedPop) {
        _didScheduleUnauthorizedPop = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You do not have permission to manage this club.'),
              backgroundColor: Color(0xFF8B1A1A),
            ),
          );
          Navigator.of(context).maybePop();
        });
      }

      return Scaffold(
        backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
        body: Center(
          child: CircularProgressIndicator(
            color: isLight ? t.accent : const Color(0xFFD4A017),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: isLight ? t.surface : const Color(0xFF111111),
        foregroundColor: isLight ? t.primaryText : Colors.white,
        title: Text(widget.isEditMode ? 'Edit Club' : 'Create Club'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLabel('NAME'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _nameController,
                  hintText: 'Robotics Club',
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.isEmpty) {
                      return 'Enter a club name.';
                    }
                    if (trimmed.length > 80) {
                      return 'Keep the name within 80 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _buildLabel('CATEGORY'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _categoryController,
                  hintText: 'Technical, Cultural, Sports...',
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Enter a category.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _buildLabel('TAGLINE'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _taglineController,
                  hintText: 'Build. Compete. Repeat.',
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.length > 120) {
                      return 'Keep the tagline within 120 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _buildLabel('DESCRIPTION'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _descriptionController,
                  hintText: 'What the club does and who it is for.',
                  maxLines: 5,
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.length > 2000) {
                      return 'Keep the description within 2000 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _buildLabel('FOUNDED'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _foundedController,
                  hintText: '2018',
                  validator: (_) => null,
                ),
                const SizedBox(height: 18),
                _buildLabel('FACULTY'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _facultyController,
                  hintText: 'Faculty coordinator or advisor',
                  validator: (_) => null,
                ),
                const SizedBox(height: 18),
                _buildLabel('LOCATION'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _locationController,
                  hintText: 'Innovation Lab, Block B',
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.length > 120) {
                      return 'Keep the location within 120 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                if (_errorText != null) ...[
                  const SizedBox(height: 18),
                  Text(
                    _errorText!,
                    style: const TextStyle(color: Color(0xFFFF8A8A)),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isLight
                          ? t.accent
                          : const Color(0xFFD4A017),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : Text(
                            widget.isEditMode ? 'SAVE CHANGES' : 'CREATE CLUB',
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

  Widget _buildLabel(String text) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: isLight ? t.secondaryText : Colors.white.withOpacity(0.45),
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required String? Function(String?) validator,
    int maxLines = 1,
  }) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Container(
      decoration: BoxDecoration(
        color: isLight ? t.inputBackground : const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLight ? t.border : Colors.white.withOpacity(0.07),
        ),
      ),
      child: TextFormField(
        controller: controller,
        validator: validator,
        maxLines: maxLines,
        style: TextStyle(color: isLight ? t.primaryText : Colors.white),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(
            color: isLight ? t.secondaryText : Colors.white.withOpacity(0.25),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
      ),
    );
  }
}
