import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';

import '../models/event_model.dart';
import '../models/interview_model.dart';
import '../models/registration_model.dart';
import '../services/firestore_service.dart';
import 'csv_import_mapper_screen.dart';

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
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111111),
        foregroundColor: Colors.white,
        title: const Text('Interview Dashboard'),
        elevation: 0,
        bottom: widget.interview.panels.length > 1
            ? TabBar(
                controller: _tabController,
                isScrollable: widget.interview.panels.length > 3,
                indicatorColor: const Color(0xFFD4A017),
                labelColor: const Color(0xFFD4A017),
                unselectedLabelColor: Colors.white54,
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
                            .map((panel) =>
                                _buildPanelQueue(interview, panel))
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
    return Center(
      child: Text('No panels configured.',
          style: TextStyle(color: Colors.white.withOpacity(0.5))),
    );
  }

  Widget _buildStatusControls(Interview interview) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
        ),
      ),
      child: Column(
        children: [
          // Current status
          Row(
            children: [
              Text('Status: ',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.5), fontSize: 13)),
              _statusChip(interview.status),
              const Spacer(),
              if (_isProcessing)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Color(0xFFD4A017)),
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
                        builder: (_) => CsvImportMapperScreen(
                          interviewId: interview.id,
                        ),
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
                if (interview.status == 'scheduled') ...[
                  _actionButton(
                    'Go Live',
                    Icons.play_arrow,
                    const Color(0xFF8B1A1A),
                    () => _updateStatus(interview.id, 'live'),
                  ),
                ],
                if (interview.status == 'live') ...[
                  _actionButton(
                    'Complete',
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
            color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _actionButton(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: _isProcessing ? null : onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildPanelQueue(Interview interview, Panel panel) {
    return StreamBuilder<List<Registration>>(
      stream: _firestoreService.streamPanelRegistrations(
          interview.id, panel.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFD4A017)),
          );
        }

        final registrations = snapshot.data ?? [];
        if (registrations.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.people_outline,
                    size: 48, color: Colors.white.withOpacity(0.2)),
                const SizedBox(height: 12),
                Text('No candidates in ${panel.name}.',
                    style:
                        TextStyle(color: Colors.white.withOpacity(0.5))),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
          itemCount: registrations.length,
          itemBuilder: (context, index) {
            final reg = registrations[index];
            final isCurrent =
                interview.currentCandidateId == reg.candidateId;
            return _buildCandidateCard(interview, reg, panel, isCurrent);
          },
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
    final statusColor = _regStatusColor(reg.status);
    final canCall = interview.status == 'live' &&
        !isCurrent &&
        interview.currentCandidateId == null &&
        (reg.status == RegistrationStatus.scheduled ||
            reg.status == RegistrationStatus.notified);

    return GestureDetector(
      onTap: () => _showCandidateDetails(context, reg),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isCurrent
              ? const Color(0xFF8B1A1A).withOpacity(0.15)
              : const Color(0xFF151515),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrent
              ? const Color(0xFFEF5350).withOpacity(0.4)
              : Colors.white.withOpacity(0.04),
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
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('${reg.slotNumber ?? '-'}',
                    style: const TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                        fontSize: 12)),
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
                          fontSize: 14),
                    ),
                    if (reg.candidateEmail != null &&
                        reg.candidateEmail!.isNotEmpty)
                      Text(reg.candidateEmail!,
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 11)),
                  ],
                ),
              ),
              // Status
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  reg.status.name.toUpperCase(),
                  style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w600),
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
                        backgroundColor: const Color(0xFFD4A017),
                        foregroundColor: Colors.black,
                        padding:
                            const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                if (isCurrent) ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isProcessing
                          ? null
                          : () => _markDone(interview.id, reg.id),
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('DONE'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isProcessing
                          ? null
                          : () => _markAbsent(interview.id, reg.id),
                      icon: const Icon(Icons.person_off, size: 16),
                      label: const Text('ABSENT'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF616161),
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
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
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111111),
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
                const Text(
                  'Candidate Details',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                _detailRow('Name', reg.candidateName ?? 'N/A'),
                const SizedBox(height: 12),
                _detailRow('Email', reg.candidateEmail ?? 'N/A'),
                const SizedBox(height: 12),
                _detailRow('Roll Number', reg.rollNumber ?? 'N/A'),
                const SizedBox(height: 24),
                const Divider(color: Colors.white24),
                const SizedBox(height: 24),
                const Text(
                  'Responses',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 16),
                if (reg.formData.isEmpty)
                  const Text('No subjective responses found.', style: TextStyle(color: Colors.white54)),
                ...reg.formData.entries.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.key, style: const TextStyle(color: Color(0xFFD4A017), fontSize: 13, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(e.value.toString(), style: const TextStyle(color: Colors.white, fontSize: 15)),
                    ],
                  ),
                )),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 14),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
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

  Future<void> _assignPanels(Interview interview,
      {required bool randomize}) async {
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
          content: Text(randomize
              ? 'Candidates randomly assigned!'
              : 'Candidates assigned to panels!'),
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
      Interview interview, Registration reg, Panel panel) async {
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
          content:
              Text('${reg.candidateName ?? 'Candidate'} has been called!'),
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

  Future<void> _markDone(String interviewId, String registrationId) async {
    setState(() => _isProcessing = true);
    try {
      await _firestoreService.markCandidateDone(
        interviewId: interviewId,
        registrationId: registrationId,
      );
    } catch (_) {}
    if (mounted) setState(() => _isProcessing = false);
  }

  Future<void> _markAbsent(String interviewId, String registrationId) async {
    setState(() => _isProcessing = true);
    try {
      await _firestoreService.markCandidateAbsent(
        interviewId: interviewId,
        registrationId: registrationId,
      );
    } catch (_) {}
    if (mounted) setState(() => _isProcessing = false);
  }
}
