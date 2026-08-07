import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/interview_model.dart';
import '../models/registration_model.dart';
import '../services/firestore_service.dart';
import '../utils/app_formatters.dart';
import '../utils/theme.dart';

class InterviewScheduleScreen extends StatefulWidget {
  const InterviewScheduleScreen({
    super.key,
    required this.interview,
    required this.eventTitle,
  });

  final Interview interview;
  final String eventTitle;

  @override
  State<InterviewScheduleScreen> createState() =>
      _InterviewScheduleScreenState();
}

class _InterviewScheduleScreenState extends State<InterviewScheduleScreen>
    with TickerProviderStateMixin {
  final FirestoreService _firestoreService = FirestoreService();
  late TabController _tabController;

  User? get _currentUser => FirebaseAuth.instance.currentUser;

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
    final panels = widget.interview.panels;
    final t = context.appTokens;
    final isLight = context.isLightMode;

    return Scaffold(
      backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: isLight ? t.surface : const Color(0xFF111111),
        foregroundColor: isLight ? t.primaryText : Colors.white,
        title: const Text('Interview Schedule'),
        elevation: 0,
        bottom: panels.length > 1
            ? TabBar(
                controller: _tabController,
                isScrollable: panels.length > 3,
                indicatorColor: isLight ? t.accent : const Color(0xFFD4A017),
                labelColor: isLight ? t.accent : const Color(0xFFD4A017),
                unselectedLabelColor: isLight
                    ? t.secondaryText
                    : Colors.white54,
                tabs: panels.map((p) => Tab(text: p.name)).toList(),
              )
            : null,
      ),
      body: panels.isEmpty
          ? Center(
              child: Text(
                'No panels configured.',
                style: TextStyle(
                  color: isLight
                      ? t.secondaryText
                      : Colors.white.withOpacity(0.5),
                ),
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: panels.map((panel) => _buildPanelTab(panel)).toList(),
            ),
    );
  }

  Widget _buildPanelTab(Panel panel) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return StreamBuilder<List<Registration>>(
      stream: _firestoreService.streamPanelRegistrations(
        widget.interview.id,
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
        if (registrations.isEmpty) {
          return Center(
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
                  'No candidates assigned to ${panel.name}.',
                  style: TextStyle(
                    color: isLight
                        ? t.secondaryText
                        : Colors.white.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          itemCount: registrations.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return _buildPanelHeader(panel);
            }
            final reg = registrations[index - 1];
            return _buildCandidateRow(reg, index);
          },
        );
      },
    );
  }

  Widget _buildPanelHeader(Panel panel) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isLight ? t.surface : const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isLight ? t.border : Colors.white.withOpacity(0.06),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFD4A017).withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.groups,
                color: Color(0xFFD4A017),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    panel.name,
                    style: TextStyle(
                      color: isLight ? t.primaryText : Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  if (panel.room.isNotEmpty)
                    Text(
                      'Room: ${panel.room}',
                      style: TextStyle(
                        color: isLight ? t.secondaryText : Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCandidateRow(Registration reg, int displayIndex) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    final isCurrentUser = _currentUser?.uid == reg.candidateId;
    final statusColor = _statusColor(reg.status);
    final statusLabel = _statusLabel(reg.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? (isLight
                  ? t.accent.withOpacity(0.08)
                  : const Color(0xFFD4A017).withOpacity(0.08))
            : (isLight ? t.surface : const Color(0xFF151515)),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCurrentUser
              ? (isLight
                    ? t.accent.withOpacity(0.3)
                    : const Color(0xFFD4A017).withOpacity(0.3))
              : (isLight ? t.border : Colors.white.withOpacity(0.04)),
        ),
      ),
      child: Row(
        children: [
          // Slot number
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isLight
                  ? t.inputBackground
                  : Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${reg.slotNumber ?? displayIndex}',
              style: TextStyle(
                color: isCurrentUser
                    ? (isLight ? t.accent : const Color(0xFFD4A017))
                    : (isLight ? t.primaryText : Colors.white70),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Candidate info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        reg.candidateName ?? 'Candidate',
                        style: TextStyle(
                          color: isCurrentUser
                              ? (isLight ? t.accent : const Color(0xFFD4A017))
                              : (isLight ? t.primaryText : Colors.white),
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 6),
                      const Text(
                        '(You)',
                        style: TextStyle(
                          color: Color(0xFFD4A017),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
                if (reg.scheduledTime != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    '${formatShortDate(reg.scheduledTime!)} at ${formatTime(reg.scheduledTime!)}',
                    style: TextStyle(
                      color: isLight ? t.secondaryText : Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Status badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                color: statusColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(RegistrationStatus status) {
    return switch (status) {
      RegistrationStatus.registered => const Color(0xFF90CAF9),
      RegistrationStatus.scheduled => const Color(0xFFFFA726),
      RegistrationStatus.notified => const Color(0xFFFFEB3B),
      RegistrationStatus.called => const Color(0xFFEF5350),
      RegistrationStatus.done => const Color(0xFF66BB6A),
      RegistrationStatus.absent => const Color(0xFF9E9E9E),
    };
  }

  String _statusLabel(RegistrationStatus status) {
    return switch (status) {
      RegistrationStatus.registered => 'Registered',
      RegistrationStatus.scheduled => 'Scheduled',
      RegistrationStatus.notified => 'Notified',
      RegistrationStatus.called => 'In Progress',
      RegistrationStatus.done => 'Done',
      RegistrationStatus.absent => 'Absent',
    };
  }
}
