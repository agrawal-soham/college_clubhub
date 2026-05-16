import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/club_model.dart';
import '../models/requests/create_club_request.dart';
import '../providers/user_membership_provider.dart';
import '../services/firestore_service.dart';

class ClubFormScreen extends StatefulWidget {
  const ClubFormScreen({super.key, this.existingClub});

  final Club? existingClub;

  bool get isEditMode => existingClub != null;

  @override
  State<ClubFormScreen> createState() => _ClubFormScreenState();
}

class _ClubFormScreenState extends State<ClubFormScreen> {
  static final List<_ThemePreset> _defaultPresets = <_ThemePreset>[
    _ThemePreset(
      name: 'Midnight Circuit',
      cardGradientValues: const <int>[0xFF050A1A, 0xFF1A2A6B],
      bannerGradientValues: const <int>[0xFF050A1A, 0xFF0F4C6B, 0xFFD4A017],
    ),
    _ThemePreset(
      name: 'Crimson Stage',
      cardGradientValues: const <int>[0xFF1A0505, 0xFF6B0F0F],
      bannerGradientValues: const <int>[0xFF1A0505, 0xFF8B1A1A, 0xFFD4A017],
    ),
    _ThemePreset(
      name: 'Emerald Forum',
      cardGradientValues: const <int>[0xFF051A05, 0xFF1A6B1A],
      bannerGradientValues: const <int>[0xFF051A05, 0xFF1A6B1A, 0xFF8FD694],
    ),
    _ThemePreset(
      name: 'Copper Arena',
      cardGradientValues: const <int>[0xFF1B1208, 0xFF8B5E3C],
      bannerGradientValues: const <int>[0xFF1B1208, 0xFF8B5E3C, 0xFFE2B46A],
    ),
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emojiController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _taglineController = TextEditingController();
  final TextEditingController _foundedController = TextEditingController();
  final TextEditingController _facultyController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();

  late List<_ThemePreset> _themePresets;
  int _selectedThemeIndex = 0;
  bool _isSaving = false;
  String? _errorText;
  bool _didScheduleUnauthorizedPop = false;

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    final existingClub = widget.existingClub;
    _nameController.text = existingClub?.name ?? '';
    _emojiController.text = existingClub?.emoji ?? '';
    _categoryController.text = existingClub?.category ?? '';
    _descriptionController.text = existingClub?.description ?? '';
    _taglineController.text = existingClub?.tagline ?? '';
    _foundedController.text = existingClub?.founded ?? '';
    _facultyController.text = existingClub?.faculty ?? '';
    _locationController.text = existingClub?.location ?? '';
    _themePresets = _buildThemePresets(existingClub);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emojiController.dispose();
    _categoryController.dispose();
    _descriptionController.dispose();
    _taglineController.dispose();
    _foundedController.dispose();
    _facultyController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  List<_ThemePreset> _buildThemePresets(Club? club) {
    final presets = List<_ThemePreset>.from(_defaultPresets);
    if (club == null) {
      return presets;
    }

    final existingPreset = _ThemePreset(
      name: 'Current Theme',
      cardGradientValues: club.cardGradient
          .map((color) => color.value)
          .toList(),
      bannerGradientValues: club.bannerGradient
          .map((color) => color.value)
          .toList(),
    );

    final matchedIndex = presets.indexWhere(
      (preset) => preset.matches(existingPreset),
    );
    if (matchedIndex >= 0) {
      _selectedThemeIndex = matchedIndex;
      return presets;
    }

    presets.insert(0, existingPreset);
    _selectedThemeIndex = 0;
    return presets;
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

    final selectedTheme = _themePresets[_selectedThemeIndex];
    final request = CreateClubRequest(
      name: _nameController.text.trim(),
      emoji: _emojiController.text.trim(),
      category: _categoryController.text.trim(),
      description: _descriptionController.text.trim(),
      tagline: _taglineController.text.trim(),
      founded: _foundedController.text.trim(),
      faculty: _facultyController.text.trim(),
      location: _locationController.text.trim(),
      cardGradientValues: selectedTheme.cardGradientValues,
      bannerGradientValues: selectedTheme.bannerGradientValues,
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
    final memberships = context.watch<UserMembershipProvider>();
    final isAllowed = widget.isEditMode
        ? memberships.isAppAdmin
        : memberships.isAppAdmin;

    if (memberships.isLoading && !memberships.hasLoaded) {
      return const Scaffold(
        backgroundColor: Color(0xFF0D0D0D),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFD4A017)),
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

      return const Scaffold(
        backgroundColor: Color(0xFF0D0D0D),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFD4A017)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111111),
        foregroundColor: Colors.white,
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
                _buildLabel('EMOJI'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _emojiController,
                  hintText: 'Use one emoji',
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Enter a club emoji.';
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
                _buildLabel('THEME'),
                const SizedBox(height: 10),
                Column(
                  children: List<Widget>.generate(_themePresets.length, (
                    index,
                  ) {
                    final preset = _themePresets[index];
                    final isSelected = _selectedThemeIndex == index;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: _isSaving
                            ? null
                            : () => setState(() => _selectedThemeIndex = index),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1A1A),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFFD4A017)
                                  : Colors.white.withOpacity(0.08),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      preset.name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _buildGradientPreview(
                                      label: 'Card',
                                      values: preset.cardGradientValues,
                                    ),
                                    const SizedBox(height: 8),
                                    _buildGradientPreview(
                                      label: 'Banner',
                                      values: preset.bannerGradientValues,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Icon(
                                isSelected
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                color: isSelected
                                    ? const Color(0xFFD4A017)
                                    : Colors.white.withOpacity(0.35),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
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
                      backgroundColor: const Color(0xFFD4A017),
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

  Widget _buildGradientPreview({
    required String label,
    required List<int> values,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 48,
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 28,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: values.map((value) => Color(value)).toList(),
              ),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: Colors.white.withOpacity(0.45),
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
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: TextFormField(
        controller: controller,
        validator: validator,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.25)),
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

class _ThemePreset {
  const _ThemePreset({
    required this.name,
    required this.cardGradientValues,
    required this.bannerGradientValues,
  });

  final String name;
  final List<int> cardGradientValues;
  final List<int> bannerGradientValues;

  bool matches(_ThemePreset other) {
    return _listEquals(cardGradientValues, other.cardGradientValues) &&
        _listEquals(bannerGradientValues, other.bannerGradientValues);
  }

  bool _listEquals(List<int> left, List<int> right) {
    if (left.length != right.length) {
      return false;
    }

    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) {
        return false;
      }
    }
    return true;
  }
}
