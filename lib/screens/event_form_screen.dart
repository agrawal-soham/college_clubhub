import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/event_model.dart';
import '../models/requests/create_event_request.dart';
import '../providers/user_membership_provider.dart';
import '../services/firestore_service.dart';

class EventFormScreen extends StatefulWidget {
  const EventFormScreen({
    super.key,
    required this.clubId,
    required this.clubName,
    required this.defaultEmoji,
    this.existingEvent,
  });

  final String clubId;
  final String clubName;
  final String defaultEmoji;
  final Event? existingEvent;

  bool get isEditMode => existingEvent != null;

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  static const List<Color> _presetColors = <Color>[
    Color(0xFF1A2A6B),
    Color(0xFFD4A017),
    Color(0xFF8B1A1A),
    Color(0xFF0F4C6B),
    Color(0xFF1A6B1A),
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _venueController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();

  late DateTime _selectedDateTime;
  late Color _selectedColor;
  bool _isSaving = false;
  String? _errorText;
  bool _didScheduleUnauthorizedPop = false;

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    final existingEvent = widget.existingEvent;
    _titleController.text = existingEvent?.title ?? '';
    _descriptionController.text = existingEvent?.description ?? '';
    _venueController.text = existingEvent?.venue ?? '';
    _selectedDateTime =
        existingEvent?.date ?? DateTime.now().add(const Duration(hours: 2));
    _selectedColor = existingEvent?.accentColor ?? _presetColors.first;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _venueController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date == null || !mounted) {
      return;
    }

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );

    if (time == null) {
      return;
    }

    setState(() {
      _selectedDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!widget.isEditMode && !_selectedDateTime.isAfter(DateTime.now())) {
      setState(() {
        _errorText = 'Choose a future date and time for a new event.';
      });
      return;
    }

    final user = _currentUser;
    if (user == null) {
      setState(() => _errorText = 'You must be signed in to save an event.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final request = CreateEventRequest(
      title: _titleController.text.trim(),
      emoji: (widget.existingEvent?.emoji ?? widget.defaultEmoji).trim(),
      clubId: widget.clubId,
      clubName: widget.clubName,
      date: _selectedDateTime,
      venue: _venueController.text.trim(),
      description: _descriptionController.text.trim(),
      tag: widget.existingEvent?.tag ?? 'Others',
      accentColorValue: _selectedColor.value,
    );

    try {
      if (widget.isEditMode) {
        await _firestoreService.updateEvent(
          actorUid: user.uid,
          eventId: widget.existingEvent!.id,
          request: request,
        );
      } else {
        await _firestoreService.createEvent(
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
            ? 'Could not update the event.'
            : 'Could not create the event.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _delete() async {
    final event = widget.existingEvent;
    if (event == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text(
            'Delete Event',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            'Are you sure? This cannot be undone.',
            style: TextStyle(color: Colors.white.withOpacity(0.75)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Delete',
                style: TextStyle(color: Color(0xFF8B1A1A)),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      await _firestoreService.deleteEvent(eventId: event.id);

      if (!mounted) {
        return;
      }

      Navigator.pop(context, 'deleted');
    } catch (_) {
      setState(() => _errorText = 'Could not delete the event.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final memberships = context.watch<UserMembershipProvider>();
    final isAllowed = memberships.isExecutive(widget.clubId);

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
              content: Text('You do not have permission to manage this event.'),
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
        title: Text(widget.isEditMode ? 'Edit Event' : 'Add Event'),
        actions: [
          if (widget.isEditMode)
            IconButton(
              onPressed: _isSaving ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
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
                  widget.clubName,
                  style: const TextStyle(
                    color: Color(0xFFD4A017),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                _buildLabel('TITLE'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _titleController,
                  hintText: 'Event title',
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.isEmpty) {
                      return 'Enter an event title.';
                    }
                    if (trimmed.length > 80) {
                      return 'Keep the title within 80 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _buildLabel('DESCRIPTION'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _descriptionController,
                  hintText: 'What should members know?',
                  maxLines: 5,
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.isEmpty) {
                      return 'Enter an event description.';
                    }
                    if (trimmed.length > 2000) {
                      return 'Keep the description within 2000 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _buildLabel('DATE & TIME'),
                const SizedBox(height: 8),
                InkWell(
                  onTap: _isSaving ? null : _pickDateTime,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F1F1F),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.07)),
                    ),
                    child: Text(
                      '${_selectedDateTime.toLocal()}'.replaceFirst('.000', ''),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _buildLabel('VENUE'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _venueController,
                  hintText: 'Auditorium, Hall 2, Courtyard...',
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.isEmpty) {
                      return 'Enter a venue.';
                    }
                    if (trimmed.length > 120) {
                      return 'Keep the venue within 120 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                _buildLabel('CATEGORY'),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F1F1F),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.07)),
                  ),
                  child: Text(
                    'This event category is set automatically from the club category.',
                    style: TextStyle(color: Colors.white.withOpacity(0.7)),
                  ),
                ),
                const SizedBox(height: 18),
                _buildLabel('ACCENT COLOR'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _presetColors.map((color) {
                    final isSelected = color.value == _selectedColor.value;
                    return GestureDetector(
                      onTap: _isSaving
                          ? null
                          : () => setState(() => _selectedColor = color),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? Colors.white
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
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
                            widget.isEditMode ? 'SAVE CHANGES' : 'CREATE EVENT',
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
