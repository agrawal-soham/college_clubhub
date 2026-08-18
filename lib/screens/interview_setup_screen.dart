import 'package:flutter/material.dart';

import '../models/interview_model.dart';
import '../models/requests/create_event_request.dart';
import '../services/firestore_service.dart';
import '../utils/theme.dart';

class InterviewSetupScreen extends StatefulWidget {
  const InterviewSetupScreen({
    super.key,
    this.eventId,
    required this.clubId,
    this.existingInterview,
    this.pendingEventRequest,
    this.actorUid,
  });

  final String? eventId;
  final String clubId;
  final Interview? existingInterview;
  final CreateEventRequest? pendingEventRequest;
  final String? actorUid;

  @override
  State<InterviewSetupScreen> createState() => _InterviewSetupScreenState();
}

class _InterviewSetupScreenState extends State<InterviewSetupScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _googleFormUrlController =
      TextEditingController();

  // Registration config
  DateTime _deadline = DateTime.now().add(const Duration(days: 7));

  // Panels
  final List<_EditablePanel> _panels = [
    _EditablePanel(
      nameController: TextEditingController(text: 'Panel 1'),
      roomController: TextEditingController(),
    ),
  ];

  // Scheduling
  DateTime _interviewStartTime = DateTime.now().add(
    const Duration(days: 8, hours: 10),
  );
  int _slotDurationMinutes = 10;
  int _breakDurationMinutes = 5;
  int _breakAfterEveryNSlots = 5;
  int? _maxCandidatesPerDay;

  bool _isSaving = false;
  bool _isLoading = true;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _loadInterviewData();
  }

  Future<void> _loadInterviewData() async {
    Interview? existing = widget.existingInterview;
    if (existing == null && widget.eventId != null) {
      try {
        existing = await _firestoreService.getInterview(widget.eventId!);
      } catch (e) {
        // Ignore error and use defaults if failed to fetch
      }
    }

    if (existing != null) {
      setState(() {
        _googleFormUrlController.text = existing!.googleFormUrl ?? '';
        _deadline = existing.deadline;
        _slotDurationMinutes = existing.slotDurationMinutes;
        _breakDurationMinutes = existing.breakDurationMinutes;
        _breakAfterEveryNSlots = existing.breakAfterEveryNSlots;
        _interviewStartTime =
            existing.interviewStartTime ?? _interviewStartTime;
        _maxCandidatesPerDay = existing.maxCandidatesPerDay;

        _panels.clear();
        for (final p in existing.panels) {
          _panels.add(
            _EditablePanel(
              id: p.id,
              nameController: TextEditingController(text: p.name),
              roomController: TextEditingController(text: p.room),
            ),
          );
        }

        if (_panels.isEmpty) {
          _panels.add(
            _EditablePanel(
              nameController: TextEditingController(text: 'Panel 1'),
              roomController: TextEditingController(),
            ),
          );
        }
      });
    }

    setState(() {
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _googleFormUrlController.dispose();
    for (final p in _panels) {
      p.nameController.dispose();
      p.roomController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Scaffold(
      backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: isLight ? t.surface : const Color(0xFF111111),
        foregroundColor: isLight ? t.primaryText : Colors.white,
        title: const Text('Configure Interview'),
        elevation: 0,
      ),
      body: SafeArea(
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: isLight ? t.accent : const Color(0xFFD4A017),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section 1: Registration Setup
                    _sectionTitle('Registration Setup'),
                    const SizedBox(height: 14),
                    _buildGoogleFormUrlField(),
                    _buildDeadlinePicker(),
                    const SizedBox(height: 28),

                    // Section 3: Panels
                    _sectionTitle('Panels'),
                    const SizedBox(height: 14),
                    ..._panels.asMap().entries.map(
                      (entry) => _buildPanelEditor(entry.key, entry.value),
                    ),
                    _addButton('Add Panel', () {
                      setState(() {
                        _panels.add(
                          _EditablePanel(
                            nameController: TextEditingController(
                              text: 'Panel ${_panels.length + 1}',
                            ),
                            roomController: TextEditingController(),
                          ),
                        );
                      });
                    }),
                    const SizedBox(height: 28),

                    // Section 4: Time Configuration
                    _sectionTitle('Time Configuration'),
                    const SizedBox(height: 14),
                    _buildStartTimePicker(),
                    const SizedBox(height: 14),
                    _buildNumberField(
                      'Slot Duration (minutes)',
                      _slotDurationMinutes,
                      (v) {
                        setState(() => _slotDurationMinutes = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    _buildNumberField(
                      'Break Duration (minutes)',
                      _breakDurationMinutes,
                      (v) {
                        setState(() => _breakDurationMinutes = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    _buildNumberField(
                      'Break After Every N Candidates',
                      _breakAfterEveryNSlots,
                      (v) {
                        setState(() => _breakAfterEveryNSlots = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    _buildNumberField(
                      'Max Candidates Per Day (0 = Unlimited)',
                      _maxCandidatesPerDay ?? 0,
                      (v) {
                        setState(() => _maxCandidatesPerDay = v > 0 ? v : null);
                      },
                    ),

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
                            : const Text(
                                'SAVE INTERVIEW CONFIG',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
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
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Text(
      text,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: isLight ? t.primaryText : Colors.white,
      ),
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

  Widget _buildPanelEditor(int index, _EditablePanel panel) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isLight ? t.surface : const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLight ? t.border : Colors.white.withOpacity(0.06),
        ),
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
                  icon: Icon(
                    Icons.delete_outline,
                    color: isLight
                        ? const Color(0xFF8B1A1A)
                        : const Color(0xFF8B1A1A),
                    size: 20,
                  ),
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

  Widget _buildNumberField(
    String label,
    int value,
    ValueChanged<int> onChanged,
  ) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_label(label.toUpperCase()), const SizedBox(height: 4)],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: isLight ? t.inputBackground : const Color(0xFF1F1F1F),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isLight ? t.border : Colors.white.withOpacity(0.07),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(
                  Icons.remove,
                  color: isLight ? t.secondaryText : Colors.white54,
                  size: 18,
                ),
                onPressed: () {
                  if (value > 1) onChanged(value - 1);
                },
              ),
              Text(
                '$value',
                style: TextStyle(
                  color: isLight ? t.primaryText : Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.add,
                  color: isLight ? t.secondaryText : Colors.white54,
                  size: 18,
                ),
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
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: isLight ? t.inputBackground : const Color(0xFF1F1F1F),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isLight ? t.border : Colors.white.withOpacity(0.07),
            ),
          ),
          child: TextField(
            controller: controller,
            style: TextStyle(
              color: isLight ? t.primaryText : Colors.white,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: isLight
                    ? t.secondaryText
                    : Colors.white.withOpacity(0.2),
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _label(String text) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Text(
      text,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: isLight ? t.secondaryText : Colors.white.withOpacity(0.4),
        letterSpacing: 1.1,
      ),
    );
  }

  Widget _datePicker({
    required String label,
    required DateTime date,
    required ValueChanged<DateTime> onPicked,
  }) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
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
              color: isLight ? t.inputBackground : const Color(0xFF1F1F1F),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isLight ? t.border : Colors.white.withOpacity(0.07),
              ),
            ),
            child: Text(
              '${date.toLocal()}'.replaceFirst('.000', ''),
              style: TextStyle(
                color: isLight ? t.primaryText : Colors.white,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _addButton(String label, VoidCallback onTap) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(
        Icons.add_circle_outline,
        color: isLight ? t.accent : const Color(0xFFD4A017),
        size: 18,
      ),
      label: Text(
        label,
        style: TextStyle(
          color: isLight ? t.accent : const Color(0xFFD4A017),
          fontSize: 13,
        ),
      ),
    );
  }

  // --- Save ---

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      String currentEventId = widget.eventId ?? '';
      
      if (widget.pendingEventRequest != null && widget.actorUid != null) {
        currentEventId = await _firestoreService.createEvent(
          actorUid: widget.actorUid!,
          request: widget.pendingEventRequest!,
        );
      }

      if (currentEventId.isEmpty) {
        throw Exception('Event ID is missing. Cannot save interview.');
      }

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
        id: currentEventId,
        eventId: currentEventId,
        clubId: widget.clubId,
        deadline: _deadline,
        formFields: const [],
        panels: panels,
        registrationType: 'googleForm',
        googleFormUrl: _googleFormUrlController.text.trim().isNotEmpty
            ? _googleFormUrlController.text.trim()
            : null,
        slotDurationMinutes: _slotDurationMinutes,
        breakDurationMinutes: _breakDurationMinutes,
        breakAfterEveryNSlots: _breakAfterEveryNSlots,
        interviewStartTime: _interviewStartTime,
        status: widget.existingInterview?.status ?? 'registration',
        maxCandidatesPerDay: _maxCandidatesPerDay,
      );

      await _firestoreService.upsertInterview(interview);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Interview configuration saved!'),
          backgroundColor: Color(0xFF2E7D32),
        ),
      );
      // Return 'created' instead of 'saved' if this was a new event being created
      Navigator.pop(context, widget.pendingEventRequest != null ? 'created' : 'saved');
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
