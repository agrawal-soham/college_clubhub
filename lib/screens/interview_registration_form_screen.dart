import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/interview_model.dart';
import '../services/firestore_service.dart';
import '../utils/theme.dart';

class InterviewRegistrationFormScreen extends StatefulWidget {
  const InterviewRegistrationFormScreen({
    super.key,
    required this.interview,
    required this.eventTitle,
  });

  final Interview interview;
  final String eventTitle;

  @override
  State<InterviewRegistrationFormScreen> createState() =>
      _InterviewRegistrationFormScreenState();
}

class _InterviewRegistrationFormScreenState
    extends State<InterviewRegistrationFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final FirestoreService _firestoreService = FirestoreService();
  final Map<String, dynamic> _formValues = {};
  bool _isSaving = false;
  String? _errorText;

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Scaffold(
      backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: isLight ? t.surface : const Color(0xFF111111),
        foregroundColor: isLight ? t.primaryText : Colors.white,
        title: const Text('Registration Form'),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.eventTitle,
                  style: TextStyle(
                    color: isLight ? t.accent : const Color(0xFFD4A017),
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Fill in the form below to register for this interview.',
                  style: TextStyle(
                    color: isLight
                        ? t.secondaryText
                        : Colors.white.withOpacity(0.5),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 24),
                ...widget.interview.formFields.map(_buildField),
                if (_errorText != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _errorText!,
                    style: const TextStyle(color: Color(0xFFFF8A8A)),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isLight
                          ? t.accent
                          : const Color(0xFFD4A017),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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
                        : const Text(
                            'SUBMIT REGISTRATION',
                            style: TextStyle(fontWeight: FontWeight.w600),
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

  Widget _buildField(InterviewFormField field) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel(field.label, field.required),
          const SizedBox(height: 8),
          if (field.type == 'text')
            _buildTextField(field)
          else if (field.type == 'select')
            _buildSelectField(field)
          else if (field.type == 'checkbox')
            _buildCheckboxField(field),
        ],
      ),
    );
  }

  Widget _buildLabel(String text, bool required) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Row(
      children: [
        Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isLight ? t.secondaryText : Colors.white.withOpacity(0.45),
            letterSpacing: 1.2,
          ),
        ),
        if (required) ...[
          const SizedBox(width: 4),
          const Text(
            '*',
            style: TextStyle(color: Color(0xFFEF5350), fontSize: 13),
          ),
        ],
      ],
    );
  }

  Widget _buildTextField(InterviewFormField field) {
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
        style: TextStyle(color: isLight ? t.primaryText : Colors.white),
        decoration: InputDecoration(
          hintText: 'Enter ${field.label.toLowerCase()}',
          hintStyle: TextStyle(
            color: isLight ? t.secondaryText : Colors.white.withOpacity(0.25),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
        validator: (value) {
          if (field.required && (value == null || value.trim().isEmpty)) {
            return '${field.label} is required.';
          }
          return null;
        },
        onSaved: (value) {
          _formValues[field.id] = value?.trim() ?? '';
        },
      ),
    );
  }

  Widget _buildSelectField(InterviewFormField field) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    final options = field.options ?? [];
    return Container(
      decoration: BoxDecoration(
        color: isLight ? t.inputBackground : const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLight ? t.border : Colors.white.withOpacity(0.07),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DropdownButtonFormField<String>(
        dropdownColor: isLight ? t.surface : const Color(0xFF2A2A2A),
        style: TextStyle(color: isLight ? t.primaryText : Colors.white),
        decoration: const InputDecoration(border: InputBorder.none),
        hint: Text(
          'Select ${field.label.toLowerCase()}',
          style: TextStyle(
            color: isLight ? t.secondaryText : Colors.white.withOpacity(0.25),
          ),
        ),
        items: options
            .map((opt) => DropdownMenuItem(value: opt, child: Text(opt)))
            .toList(),
        validator: (value) {
          if (field.required && (value == null || value.isEmpty)) {
            return '${field.label} is required.';
          }
          return null;
        },
        onSaved: (value) {
          _formValues[field.id] = value ?? '';
        },
        onChanged: (_) {},
      ),
    );
  }

  Widget _buildCheckboxField(InterviewFormField field) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return StatefulBuilder(
      builder: (context, setLocalState) {
        final checked = _formValues[field.id] == true;
        return InkWell(
          onTap: () {
            setLocalState(() {
              _formValues[field.id] = !checked;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                  checked ? Icons.check_box : Icons.check_box_outline_blank,
                  color: checked
                      ? (isLight ? t.accent : const Color(0xFFD4A017))
                      : (isLight
                            ? t.secondaryText
                            : Colors.white.withOpacity(0.3)),
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    field.label,
                    style: TextStyle(
                      color: isLight
                          ? t.primaryText
                          : Colors.white.withOpacity(0.8),
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    final user = _currentUser;
    if (user == null) {
      setState(() => _errorText = 'You must be signed in.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      await _firestoreService.registerForInterview(
        interviewId: widget.interview.id,
        candidateId: user.uid,
        formData: Map<String, dynamic>.from(_formValues),
        candidateName: user.displayName ?? user.email ?? '',
        candidateEmail: user.email,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration successful!'),
          backgroundColor: Color(0xFF2E7D32),
        ),
      );

      Navigator.pop(context, 'registered');
    } catch (e) {
      setState(() {
        _errorText = 'Could not register. ${e.toString()}';
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}
