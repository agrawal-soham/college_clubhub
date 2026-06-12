import 'package:flutter/material.dart';

import '../models/interview_model.dart';
import '../services/firestore_service.dart';

class InterviewSetupScreen extends StatefulWidget {
  const InterviewSetupScreen({
    super.key,
    required this.eventId,
    required this.clubId,
    this.existingInterview,
  });

  final String eventId;
  final String clubId;
  final Interview? existingInterview;

  @override
  State<InterviewSetupScreen> createState() => _InterviewSetupScreenState();
}

class _InterviewSetupScreenState extends State<InterviewSetupScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _googleFormUrlController =
      TextEditingController();

  // Registration config
  String _registrationType = 'inApp';
  DateTime _deadline = DateTime.now().add(const Duration(days: 7));

  // Form fields
  final List<_EditableFormField> _formFields = [];

  // Panels
  final List<_EditablePanel> _panels = [
    _EditablePanel(
      nameController: TextEditingController(text: 'Panel 1'),
      roomController: TextEditingController(),
    ),
  ];

  // Scheduling
  DateTime _interviewStartTime =
      DateTime.now().add(const Duration(days: 8, hours: 10));
  int _slotDurationMinutes = 10;
  int _breakDurationMinutes = 5;
  int _breakAfterEveryNSlots = 5;

  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingInterview;
    if (existing != null) {
      _registrationType = existing.registrationType;
      _googleFormUrlController.text = existing.googleFormUrl ?? '';
      _deadline = existing.deadline;
      _slotDurationMinutes = existing.slotDurationMinutes;
      _breakDurationMinutes = existing.breakDurationMinutes;
      _breakAfterEveryNSlots = existing.breakAfterEveryNSlots;
      _interviewStartTime =
          existing.interviewStartTime ?? _interviewStartTime;

      _formFields.clear();
      for (final f in existing.formFields) {
        _formFields.add(_EditableFormField(
          labelController: TextEditingController(text: f.label),
          type: f.type,
          optionsController:
              TextEditingController(text: f.options?.join(', ') ?? ''),
          required: f.required,
        ));
      }

      _panels.clear();
      for (final p in existing.panels) {
        _panels.add(_EditablePanel(
          id: p.id,
          nameController: TextEditingController(text: p.name),
          roomController: TextEditingController(text: p.room),
        ));
      }

      if (_panels.isEmpty) {
        _panels.add(_EditablePanel(
          nameController: TextEditingController(text: 'Panel 1'),
          roomController: TextEditingController(),
        ));
      }
    }
  }

  @override
  void dispose() {
    _googleFormUrlController.dispose();
    for (final f in _formFields) {
      f.labelController.dispose();
      f.optionsController.dispose();
    }
    for (final p in _panels) {
      p.nameController.dispose();
      p.roomController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111111),
        foregroundColor: Colors.white,
        title: const Text('Configure Interview'),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section 1: Registration Setup
              _sectionTitle('Registration Setup'),
              const SizedBox(height: 14),
              _buildRegistrationTypeSelector(),
              const SizedBox(height: 14),
              if (_registrationType == 'googleForm' ||
                  _registrationType == 'both')
                _buildGoogleFormUrlField(),
              _buildDeadlinePicker(),
              const SizedBox(height: 28),

              // Section 2: Form Fields (for inApp)
              if (_registrationType == 'inApp' ||
                  _registrationType == 'both') ...[
                _sectionTitle('Form Fields'),
                const SizedBox(height: 8),
                Text(
                  'Define the registration form fields candidates will fill.',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.4), fontSize: 12),
                ),
                const SizedBox(height: 14),
                ..._formFields.asMap().entries.map((entry) =>
                    _buildFormFieldEditor(entry.key, entry.value)),
                _addButton('Add Field', () {
                  setState(() {
                    _formFields.add(_EditableFormField(
                      labelController: TextEditingController(),
                      type: 'text',
                      optionsController: TextEditingController(),
                      required: false,
                    ));
                  });
                }),
                const SizedBox(height: 28),
              ],

              // Section 3: Panels
              _sectionTitle('Panels'),
              const SizedBox(height: 14),
              ..._panels.asMap().entries.map(
                  (entry) => _buildPanelEditor(entry.key, entry.value)),
              _addButton('Add Panel', () {
                setState(() {
                  _panels.add(_EditablePanel(
                    nameController: TextEditingController(
                        text: 'Panel ${_panels.length + 1}'),
                    roomController: TextEditingController(),
                  ));
                });
              }),
              const SizedBox(height: 28),

              // Section 4: Time Configuration
              _sectionTitle('Time Configuration'),
              const SizedBox(height: 14),
              _buildStartTimePicker(),
              const SizedBox(height: 14),
              _buildNumberField(
                  'Slot Duration (minutes)', _slotDurationMinutes, (v) {
                setState(() => _slotDurationMinutes = v);
              }),
              const SizedBox(height: 14),
              _buildNumberField(
                  'Break Duration (minutes)', _breakDurationMinutes, (v) {
                setState(() => _breakDurationMinutes = v);
              }),
              const SizedBox(height: 14),
              _buildNumberField(
                  'Break After Every N Candidates', _breakAfterEveryNSlots,
                  (v) {
                setState(() => _breakAfterEveryNSlots = v);
              }),

              if (_errorText != null) ...[
                const SizedBox(height: 16),
                Text(_errorText!,
                    style: const TextStyle(color: Color(0xFFFF8A8A))),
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
                      : const Text('SAVE INTERVIEW CONFIG',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- UI Builders ---

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }

  Widget _buildRegistrationTypeSelector() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Column(
        children: [
          _radioTile('In-App Form', 'inApp'),
          Divider(height: 1, color: Colors.white.withOpacity(0.05)),
          _radioTile('Google Form Link', 'googleForm'),
          Divider(height: 1, color: Colors.white.withOpacity(0.05)),
          _radioTile('Both (In-App + Google Form)', 'both'),
        ],
      ),
    );
  }

  Widget _radioTile(String label, String value) {
    return RadioListTile<String>(
      title:
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
      value: value,
      groupValue: _registrationType,
      activeColor: const Color(0xFFD4A017),
      onChanged: (v) {
        if (v != null) setState(() => _registrationType = v);
      },
    );
  }

  Widget _buildGoogleFormUrlField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: _inputField(
        controller: _googleFormUrlController,
        hint: 'https://forms.google.com/...',
        label: 'GOOGLE FORM URL',
      ),
    );
  }

  Widget _buildDeadlinePicker() {
    return _datePicker(
      label: 'REGISTRATION DEADLINE',
      date: _deadline,
      onPicked: (dt) => setState(() => _deadline = dt),
    );
  }

  Widget _buildStartTimePicker() {
    return _datePicker(
      label: 'INTERVIEW START TIME',
      date: _interviewStartTime,
      onPicked: (dt) => setState(() => _interviewStartTime = dt),
    );
  }

  Widget _buildFormFieldEditor(int index, _EditableFormField field) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _inputField(
                  controller: field.labelController,
                  hint: 'Field label',
                  label: 'LABEL',
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    color: Color(0xFF8B1A1A), size: 20),
                onPressed: () {
                  setState(() {
                    field.labelController.dispose();
                    field.optionsController.dispose();
                    _formFields.removeAt(index);
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _typeDropdown(field),
              ),
              const SizedBox(width: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: field.required,
                    activeColor: const Color(0xFFD4A017),
                    onChanged: (v) =>
                        setState(() => field.required = v ?? false),
                  ),
                  Text('Required',
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.7), fontSize: 12)),
                ],
              ),
            ],
          ),
          if (field.type == 'select') ...[
            const SizedBox(height: 10),
            _inputField(
              controller: field.optionsController,
              hint: 'Option 1, Option 2, Option 3',
              label: 'OPTIONS (comma-separated)',
            ),
          ],
        ],
      ),
    );
  }

  Widget _typeDropdown(_EditableFormField field) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: DropdownButton<String>(
        value: field.type,
        dropdownColor: const Color(0xFF2A2A2A),
        underline: const SizedBox.shrink(),
        style: const TextStyle(color: Colors.white, fontSize: 13),
        items: const [
          DropdownMenuItem(value: 'text', child: Text('Text')),
          DropdownMenuItem(value: 'select', child: Text('Dropdown')),
          DropdownMenuItem(value: 'checkbox', child: Text('Checkbox')),
        ],
        onChanged: (v) {
          if (v != null) setState(() => field.type = v);
        },
      ),
    );
  }

  Widget _buildPanelEditor(int index, _EditablePanel panel) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _inputField(
                  controller: panel.nameController,
                  hint: 'Panel name',
                  label: 'NAME',
                ),
              ),
              if (_panels.length > 1) ...[
                const SizedBox(width: 10),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: Color(0xFF8B1A1A), size: 20),
                  onPressed: () {
                    setState(() {
                      panel.nameController.dispose();
                      panel.roomController.dispose();
                      _panels.removeAt(index);
                    });
                  },
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          _inputField(
            controller: panel.roomController,
            hint: 'Room / Venue',
            label: 'ROOM',
          ),
        ],
      ),
    );
  }

  Widget _buildNumberField(String label, int value, ValueChanged<int> onChanged) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(label.toUpperCase()),
              const SizedBox(height: 4),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1F1F1F),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.07)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.remove, color: Colors.white54, size: 18),
                onPressed: () {
                  if (value > 1) onChanged(value - 1);
                },
              ),
              Text('$value',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15)),
              IconButton(
                icon: const Icon(Icons.add, color: Colors.white54, size: 18),
                onPressed: () => onChanged(value + 1),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required String label,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1F1F1F),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.07)),
          ),
          child: TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.2)),
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: Colors.white.withOpacity(0.4),
        letterSpacing: 1.1,
      ),
    );
  }

  Widget _datePicker({
    required String label,
    required DateTime date,
    required ValueChanged<DateTime> onPicked,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 6),
        InkWell(
          onTap: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: date,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
            );
            if (d == null || !mounted) return;

            final t = await showTimePicker(
              context: context,
              initialTime: TimeOfDay.fromDateTime(date),
            );
            if (t == null) return;

            onPicked(DateTime(d.year, d.month, d.day, t.hour, t.minute));
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF1F1F1F),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.07)),
            ),
            child: Text(
              '${date.toLocal()}'.replaceFirst('.000', ''),
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _addButton(String label, VoidCallback onTap) {
    return TextButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.add_circle_outline,
          color: Color(0xFFD4A017), size: 18),
      label: Text(label,
          style: const TextStyle(color: Color(0xFFD4A017), fontSize: 13)),
    );
  }

  // --- Save ---

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      final formFields = _formFields.map((f) {
        final options = f.type == 'select'
            ? f.optionsController.text
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList()
            : null;

        return InterviewFormField(
          id: f.labelController.text
              .trim()
              .toLowerCase()
              .replaceAll(RegExp(r'[^a-z0-9]'), '_'),
          label: f.labelController.text.trim(),
          type: f.type,
          options: options,
          required: f.required,
        );
      }).toList();

      final panels = _panels.asMap().entries.map((entry) {
        final p = entry.value;
        return Panel(
          id: p.id ?? 'panel_${entry.key + 1}',
          name: p.nameController.text.trim().isEmpty
              ? 'Panel ${entry.key + 1}'
              : p.nameController.text.trim(),
          room: p.roomController.text.trim(),
          panelistIds: [],
        );
      }).toList();

      final interview = Interview(
        id: widget.eventId,
        eventId: widget.eventId,
        clubId: widget.clubId,
        deadline: _deadline,
        formFields: formFields,
        panels: panels,
        registrationType: _registrationType,
        googleFormUrl: _googleFormUrlController.text.trim().isNotEmpty
            ? _googleFormUrlController.text.trim()
            : null,
        slotDurationMinutes: _slotDurationMinutes,
        breakDurationMinutes: _breakDurationMinutes,
        breakAfterEveryNSlots: _breakAfterEveryNSlots,
        interviewStartTime: _interviewStartTime,
        status: widget.existingInterview?.status ?? 'registration',
      );

      await _firestoreService.upsertInterview(interview);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Interview configuration saved!'),
          backgroundColor: Color(0xFF2E7D32),
        ),
      );
      Navigator.pop(context, 'saved');
    } catch (e) {
      setState(() {
        _errorText = 'Could not save: ${e.toString()}';
      });
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

// --- Helper classes ---

class _EditableFormField {
  TextEditingController labelController;
  String type;
  TextEditingController optionsController;
  bool required;

  _EditableFormField({
    required this.labelController,
    required this.type,
    required this.optionsController,
    required this.required,
  });
}

class _EditablePanel {
  String? id;
  TextEditingController nameController;
  TextEditingController roomController;

  _EditablePanel({
    this.id,
    required this.nameController,
    required this.roomController,
  });
}
