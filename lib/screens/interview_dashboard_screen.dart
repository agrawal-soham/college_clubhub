import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';

import '../models/event_model.dart';
import '../models/interview_model.dart';
import '../models/registration_model.dart';
import '../services/firestore_service.dart';
import '../utils/theme.dart';
import 'csv_import_mapper_screen.dart';
import 'interview_setup_screen.dart';

class InterviewDashboardScreen extends StatefulWidget {
  const InterviewDashboardScreen({
    super.key,
    required this.interview,
    required this.event,
  });

  final Interview interview;
  final Event event;

  @override
  State<InterviewDashboardScreen> createState() =>
      _InterviewDashboardScreenState();
}

class _InterviewDashboardScreenState extends State<InterviewDashboardScreen>
    with TickerProviderStateMixin {
  final FirestoreService _firestoreService = FirestoreService();
  late TabController _tabController;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    final panelCount = widget.interview.panels.isEmpty
        ? 1
        : widget.interview.panels.length;
    _tabController = TabController(length: panelCount, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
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
        title: const Text('Interview Dashboard'),
        elevation: 0,
        actions: [
          StreamBuilder<Interview?>(
            stream: _firestoreService.streamInterview(widget.interview.id),
            builder: (context, snapshot) {
              final currentInterview = snapshot.data ?? widget.interview;
              return PopupMenuButton<String>(
                color: isLight ? t.surface : const Color(0xFF1A1A1A),
                icon: const Icon(Icons.more_vert),
                onSelected: (value) {
                  if (value == 'edit_config') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => InterviewSetupScreen(
                          eventId: currentInterview.id,
                          clubId: currentInterview.clubId,
                          existingInterview: currentInterview,
                        ),
                      ),
                    );
                  } else if (value == 'live_update') {
                    _showLiveUpdateDialog(currentInterview);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit_config',
                    child: Text(
                      'Edit Configuration',
                      style: TextStyle(
                        color: isLight ? t.primaryText : Colors.white,
                      ),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'live_update',
                    child: Text(
                      'Set Live Update',
                      style: TextStyle(
                        color: isLight ? t.primaryText : Colors.white,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
        bottom: widget.interview.panels.length > 1
            ? TabBar(
                controller: _tabController,
                isScrollable: widget.interview.panels.length > 3,
                indicatorColor: const Color(0xFFD4A017),
                labelColor: isLight ? t.accent : const Color(0xFFD4A017),
                unselectedLabelColor: isLight
                    ? t.secondaryText
                    : Colors.white54,
                tabs: widget.interview.panels
                    .map((p) => Tab(text: p.name))
                    .toList(),
              )
            : null,
      ),
      body: StreamBuilder<Interview?>(
        stream: _firestoreService.streamInterview(widget.interview.id),
        builder: (context, interviewSnap) {
          final interview = interviewSnap.data ?? widget.interview;

          return Column(
            children: [
              _buildStatusControls(interview),
              Expanded(
                child: widget.interview.panels.isEmpty
                    ? _buildEmptyPanels()
                    : TabBarView(
                        controller: _tabController,
                        children: widget.interview.panels
                            .map((panel) => _buildPanelQueue(interview, panel))
                            .toList(),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyPanels() {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Center(
      child: Text(
        'No panels configured.',
        style: TextStyle(
          color: isLight ? t.secondaryText : Colors.white.withOpacity(0.5),
        ),
      ),
    );
  }

  Widget _buildStatusControls(Interview interview) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: isLight ? t.surface : const Color(0xFF111111),
        border: Border(
          bottom: BorderSide(
            color: isLight ? t.border : Colors.white.withOpacity(0.06),
          ),
        ),
      ),
      child: Column(
        children: [
          // Current status
          Row(
            children: [
              Text(
                'Status: ',
                style: TextStyle(
                  color: isLight
                      ? t.secondaryText
                      : Colors.white.withOpacity(0.5),
                  fontSize: 13,
                ),
              ),
              _statusChip(interview.status),
              const Spacer(),
              if (_isProcessing)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFFD4A017),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Action buttons
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (interview.status == 'registration') ...[
                  _actionButton(
                    'Import CSV',
                    Icons.upload_file,
                    const Color(0xFF2E7D32),
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            CsvImportMapperScreen(interviewId: interview.id),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _actionButton(
                    'Assign Panels',
                    Icons.shuffle,
                    const Color(0xFF1A2A6B),
                    () => _assignPanels(interview, randomize: false),
                  ),
                  const SizedBox(width: 8),
                  _actionButton(
                    'Randomize & Assign',
                    Icons.casino,
                    const Color(0xFF4A148C),
                    () => _assignPanels(interview, randomize: true),
                  ),
                  const SizedBox(width: 8),
                  _actionButton(
                    'Generate Schedule',
                    Icons.schedule,
                    const Color(0xFF0F4C6B),
                    () => _generateSchedule(interview),
                  ),
                ],
                if (interview.status == 'scheduled' ||
                    interview.status == 'paused') ...[
                  _actionButton(
                    interview.status == 'paused' ? 'Resume' : 'Go Live',
                    Icons.play_arrow,
                    const Color(0xFF8B1A1A),
                    () => _updateStatus(interview.id, 'live'),
                  ),
                  const SizedBox(width: 8),
                  if (interview.status == 'scheduled')
                    _actionButton(
                      'Revert to Registration',
                      Icons.undo,
                      const Color(0xFFE65100),
                      () => _updateStatus(interview.id, 'registration'),
                    ),
                ],
                if (interview.status == 'live') ...[
                  _actionButton(
                    'Pause',
                    Icons.pause,
                    const Color(0xFF9C27B0),
                    () => _updateStatus(interview.id, 'paused'),
                  ),
                  const SizedBox(width: 8),
                  if (_areAllPanelsCompleted(interview))
                    _actionButton(
                      'Complete Interview',
                      Icons.check_circle,
                      const Color(0xFF2E7D32),
                      () => _updateStatus(interview.id, 'completed'),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(String status) {
    final color = switch (status) {
      'registration' => const Color(0xFF2196F3),
      'scheduled' => const Color(0xFFFFA726),
      'live' => const Color(0xFFEF5350),
      'paused' => const Color(0xFF9C27B0),
      'completed' => const Color(0xFF66BB6A),
      _ => const Color(0xFF9E9E9E),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _actionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return ElevatedButton.icon(
      onPressed: _isProcessing ? null : onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildPanelQueue(Interview interview, Panel panel) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return StreamBuilder<List<Registration>>(
      stream: _firestoreService.streamPanelRegistrations(
        interview.id,
        panel.id,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(
              color: isLight ? t.accent : const Color(0xFFD4A017),
            ),
          );
        }

        final registrations = snapshot.data ?? [];
        Widget content;
        if (registrations.isEmpty) {
          content = Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.people_outline,
                  size: 48,
                  color: isLight
                      ? t.secondaryText
                      : Colors.white.withOpacity(0.2),
                ),
                const SizedBox(height: 12),
                Text(
                  'No candidates in ${panel.name}.',
                  style: TextStyle(
                    color: isLight
                        ? t.secondaryText
                        : Colors.white.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          );
        } else {
          content = ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
            itemCount: registrations.length,
            itemBuilder: (context, index) {
              final reg = registrations[index];
              final isCurrent =
                  interview.activeCandidates[panel.id] == reg.candidateId;
              return _buildCandidateCard(interview, reg, panel, isCurrent);
            },
          );
        }

        return Column(
          children: [
            if (interview.panelStatuses[panel.id] == 'completed')
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                color: isLight
                    ? const Color(0xFFE8F5E9)
                    : const Color(0xFF2E7D32).withOpacity(0.2),
                child: Text(
                  'Panel Completed',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isLight
                        ? const Color(0xFF2E7D32)
                        : const Color(0xFF66BB6A),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            if (interview.panelStatuses[panel.id] != 'completed' &&
                interview.status == 'live')
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isProcessing
                        ? null
                        : () => _confirmCompletePanel(
                            context,
                            interview,
                            panel,
                            registrations,
                          ),
                    icon: const Icon(Icons.done_all, size: 16),
                    label: const Text('MARK PANEL COMPLETED'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),
            Expanded(child: content),
          ],
        );
      },
    );
  }

  Widget _buildCandidateCard(
    Interview interview,
    Registration reg,
    Panel panel,
    bool isCurrent,
  ) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    final statusColor = _regStatusColor(reg.status);
    final isPanelCompleted = interview.panelStatuses[panel.id] == 'completed';
    final canCall =
        interview.status == 'live' &&
        !isPanelCompleted &&
        !isCurrent &&
        interview.activeCandidates[panel.id] == null &&
        (reg.status == RegistrationStatus.scheduled ||
            reg.status == RegistrationStatus.notified);

    return GestureDetector(
      onTap: () => _showCandidateDetails(context, reg),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isCurrent
              ? (isLight
                    ? const Color(0xFFFFE0E0)
                    : const Color(0xFF8B1A1A).withOpacity(0.15))
              : (isLight ? t.surface : const Color(0xFF151515)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isCurrent
                ? (isLight
                      ? const Color(0xFFEF5350).withOpacity(0.4)
                      : const Color(0xFFEF5350).withOpacity(0.4))
                : (isLight ? t.border : Colors.white.withOpacity(0.04)),
            width: isCurrent ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Slot number
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isLight
                        ? t.inputBackground
                        : Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${reg.slotNumber ?? '-'}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reg.candidateName ?? 'Candidate',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                      if (reg.candidateEmail != null &&
                          reg.candidateEmail!.isNotEmpty)
                        Text(
                          reg.candidateEmail!,
                          style: TextStyle(
                            color: isLight ? t.secondaryText : Colors.grey,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ),
                // Status
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    reg.status.name.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            // Action buttons for executive
            if (isCurrent || canCall) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  if (canCall)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing
                            ? null
                            : () => _callCandidate(interview, reg, panel),
                        icon: const Icon(Icons.call, size: 16),
                        label: const Text('CALL NEXT'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isLight
                              ? t.accent
                              : const Color(0xFFD4A017),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  if (isCurrent) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing
                            ? null
                            : () => _markDone(interview.id, reg.id, panel.id),
                        icon: const Icon(Icons.check, size: 16),
                        label: const Text('DONE'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D32),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing
                            ? null
                            : () => _markAbsent(interview.id, reg.id, panel.id),
                        icon: const Icon(Icons.person_off, size: 16),
                        label: const Text('ABSENT'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF616161),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showCandidateDetails(BuildContext context, Registration reg) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    showModalBottomSheet(
      context: context,
      backgroundColor: isLight ? t.surface : const Color(0xFF111111),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: ListView(
              controller: scrollController,
              children: [
                Text(
                  'Candidate Details',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isLight ? t.primaryText : Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                _detailRow('Name', reg.candidateName ?? 'N/A'),
                const SizedBox(height: 12),
                _detailRow('Email', reg.candidateEmail ?? 'N/A'),
                const SizedBox(height: 12),
                _detailRow('Roll Number', reg.rollNumber ?? 'N/A'),
                const SizedBox(height: 24),
                Divider(color: isLight ? t.border : Colors.white24),
                const SizedBox(height: 24),
                Text(
                  'Responses',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isLight ? t.primaryText : Colors.white70,
                  ),
                ),
                const SizedBox(height: 16),
                if (reg.formData.isEmpty)
                  Text(
                    'No subjective responses found.',
                    style: TextStyle(
                      color: isLight ? t.secondaryText : Colors.white54,
                    ),
                  ),
                ...reg.formData.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.key,
                          style: TextStyle(
                            color: isLight ? t.accent : const Color(0xFFD4A017),
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          e.value.toString(),
                          style: TextStyle(
                            color: isLight ? t.primaryText : Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: TextStyle(
              color: isLight ? t.secondaryText : Colors.white54,
              fontSize: 14,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: isLight ? t.primaryText : Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Color _regStatusColor(RegistrationStatus status) {
    return switch (status) {
      RegistrationStatus.registered => const Color(0xFF90CAF9),
      RegistrationStatus.scheduled => const Color(0xFFFFA726),
      RegistrationStatus.notified => const Color(0xFFFFEB3B),
      RegistrationStatus.called => const Color(0xFFEF5350),
      RegistrationStatus.done => const Color(0xFF66BB6A),
      RegistrationStatus.absent => const Color(0xFF9E9E9E),
    };
  }

  // --- Actions ---

  Future<void> _assignPanels(
    Interview interview, {
    required bool randomize,
  }) async {
    setState(() => _isProcessing = true);
    try {
      final panelIds = interview.panels.map((p) => p.id).toList();
      await _firestoreService.assignCandidatesToPanels(
        interviewId: interview.id,
        panelIds: panelIds,
        randomize: randomize,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            randomize
                ? 'Candidates randomly assigned!'
                : 'Candidates assigned to panels!',
          ),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: const Color(0xFF8B1A1A),
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _generateSchedule(Interview interview) async {
    setState(() => _isProcessing = true);
    try {
      await _firestoreService.generateSchedule(
        interviewId: interview.id,
        interview: interview,
      );
      await _firestoreService.updateInterviewStatus(
        interviewId: interview.id,
        status: 'scheduled',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Schedule generated!'),
          backgroundColor: Color(0xFF2E7D32),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: const Color(0xFF8B1A1A),
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _updateStatus(String interviewId, String status) async {
    setState(() => _isProcessing = true);
    try {
      await _firestoreService.updateInterviewStatus(
        interviewId: interviewId,
        status: status,
      );
    } catch (_) {}
    if (mounted) setState(() => _isProcessing = false);
  }

  Future<void> _callCandidate(
    Interview interview,
    Registration reg,
    Panel panel,
  ) async {
    setState(() => _isProcessing = true);
    try {
      // Update Firestore (sets currentCandidateId, updates reg status)
      await _firestoreService.callCandidate(
        interviewId: interview.id,
        registrationId: reg.id,
        candidateId: reg.candidateId,
        candidateName: reg.candidateName ?? 'Candidate',
        panelId: panel.id,
      );

      // Send targeted push notification via Cloud Function
      try {
        await FirebaseFunctions.instance
            .httpsCallable('callInterviewCandidate')
            .call({
              'candidateUid': reg.candidateId,
              'candidateEmail': reg.candidateEmail,
              'interviewTitle': widget.event.title,
              'clubName': widget.event.clubName,
              'interviewId': interview.id,
            });
      } catch (fcmError) {
        // Non-fatal: notification delivery failure shouldn't block the flow.
        debugPrint('FCM call failed: $fcmError');
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${reg.candidateName ?? 'Candidate'} has been called!'),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: const Color(0xFF8B1A1A),
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _markDone(
    String interviewId,
    String registrationId,
    String panelId,
  ) async {
    setState(() => _isProcessing = true);
    try {
      await _firestoreService.markCandidateDone(
        interviewId: interviewId,
        registrationId: registrationId,
        panelId: panelId,
      );
    } catch (_) {}
    if (mounted) setState(() => _isProcessing = false);
  }

  Future<void> _markAbsent(
    String interviewId,
    String registrationId,
    String panelId,
  ) async {
    setState(() => _isProcessing = true);
    try {
      await _firestoreService.markCandidateAbsent(
        interviewId: interviewId,
        registrationId: registrationId,
        panelId: panelId,
      );
    } catch (_) {}
    if (mounted) setState(() => _isProcessing = false);
  }

  bool _areAllPanelsCompleted(Interview interview) {
    if (interview.panels.isEmpty) return false;
    for (final panel in interview.panels) {
      if (interview.panelStatuses[panel.id] != 'completed') {
        return false;
      }
    }
    return true;
  }

  void _confirmCompletePanel(
    BuildContext context,
    Interview interview,
    Panel panel,
    List<Registration> registrations,
  ) {
    int uncalledCount = registrations
        .where(
          (r) =>
              r.status != RegistrationStatus.done &&
              r.status != RegistrationStatus.absent,
        )
        .length;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.isLightMode
            ? context.appTokens.surface
            : const Color(0xFF111111),
        title: Text(
          'Complete Panel',
          style: TextStyle(
            color: context.isLightMode
                ? context.appTokens.primaryText
                : Colors.white,
          ),
        ),
        content: Text(
          'Are you sure you want to end this panel? $uncalledCount students haven\'t been marked done or absent. Once completed, you cannot call any more students for this panel.',
          style: TextStyle(
            color: context.isLightMode
                ? context.appTokens.secondaryText
                : Colors.white70,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: context.isLightMode
                    ? context.appTokens.secondaryText
                    : Colors.white54,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _completePanel(interview, panel);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
            ),
            child: const Text(
              'Mark Complete',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _completePanel(Interview interview, Panel panel) async {
    setState(() => _isProcessing = true);
    try {
      await _firestoreService.completePanel(
        interviewId: interview.id,
        panelId: panel.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${panel.name} marked as completed.'),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: const Color(0xFF8B1A1A),
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showLiveUpdateDialog(Interview interview) {
    final controller = TextEditingController(text: interview.liveMessage);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.isLightMode
            ? context.appTokens.surface
            : const Color(0xFF111111),
        title: Text(
          'Set Live Update',
          style: TextStyle(
            color: context.isLightMode
                ? context.appTokens.primaryText
                : Colors.white,
          ),
        ),
        content: TextField(
          controller: controller,
          style: TextStyle(
            color: context.isLightMode
                ? context.appTokens.primaryText
                : Colors.white,
          ),
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Enter message to broadcast to all candidates...',
            hintStyle: TextStyle(
              color: context.isLightMode
                  ? context.appTokens.secondaryText
                  : Colors.white.withOpacity(0.4),
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(
                color: context.isLightMode
                    ? context.appTokens.border
                    : Colors.white.withOpacity(0.1),
              ),
            ),
            focusedBorder: const OutlineInputBorder(
              borderSide: BorderSide(color: Color(0xFFD4A017)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: context.isLightMode
                    ? context.appTokens.secondaryText
                    : Colors.white54,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _firestoreService.updateLiveMessage(
                interview.id,
                controller.text.trim(),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: context.isLightMode
                  ? context.appTokens.accent
                  : const Color(0xFFD4A017),
            ),
            child: const Text('Save', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }
}
