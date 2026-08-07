import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/event_model.dart';
import '../models/interview_model.dart';
import '../models/registration_model.dart';
import '../services/firestore_service.dart';
import '../utils/app_formatters.dart';
import '../utils/theme.dart';
import 'interview_registration_form_screen.dart';
import 'interview_schedule_screen.dart';
import 'interview_dashboard_screen.dart';
import '../providers/user_membership_provider.dart';
import 'package:provider/provider.dart';

class InterviewDetailScreen extends StatefulWidget {
  const InterviewDetailScreen({super.key, required this.event});

  final Event event;

  @override
  State<InterviewDetailScreen> createState() => _InterviewDetailScreenState();
}

class _InterviewDetailScreenState extends State<InterviewDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();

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
        title: const Text('Interview Details'),
        elevation: 0,
      ),
      body: StreamBuilder<Interview?>(
        stream: _firestoreService.streamInterview(widget.event.id),
        builder: (context, interviewSnapshot) {
          if (interviewSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFD4A017)),
            );
          }

          final interview = interviewSnapshot.data;
          if (interview == null) {
            return _buildNoInterview();
          }

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                _buildStatusBadge(interview),
                const SizedBox(height: 20),
                if (interview.liveMessage != null &&
                    interview.liveMessage!.isNotEmpty) ...[
                  _buildLiveMessageBanner(interview),
                  const SizedBox(height: 20),
                ],
                _buildEventInfoCard(),
                const SizedBox(height: 20),
                if (interview.status == 'live') _buildLiveBanner(interview),
                if (interview.status == 'live') const SizedBox(height: 20),
                _buildPhaseContent(interview),
                const SizedBox(height: 24),
                _buildExecutiveActions(interview),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildNoInterview() {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 48,
            color: isLight ? t.secondaryText : Colors.white.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'Interview not configured yet.',
            style: TextStyle(
              color: isLight ? t.secondaryText : Colors.white.withOpacity(0.5),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: (isLight ? t.accent : const Color(0xFFD4A017)).withOpacity(
                0.2,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Interview',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFFD4A017),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            widget.event.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: isLight ? t.primaryText : Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            'by ${widget.event.clubName}',
            style: TextStyle(
              fontSize: 14,
              color: isLight ? t.secondaryText : Colors.white.withOpacity(0.6),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLiveMessageBanner(Interview interview) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: (isLight ? t.accent : const Color(0xFFD4A017)).withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (isLight ? t.accent : const Color(0xFFD4A017)).withOpacity(
            0.3,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            color: isLight ? t.accent : const Color(0xFFD4A017),
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Live Update',
                  style: TextStyle(
                    color: isLight ? t.accent : const Color(0xFFD4A017),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  interview.liveMessage!,
                  style: TextStyle(
                    color: isLight ? t.primaryText : Colors.white,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(Interview interview) {
    final color = switch (interview.status) {
      'registration' => const Color(0xFF2196F3),
      'scheduled' => const Color(0xFFFFA726),
      'live' => const Color(0xFFEF5350),
      'completed' => const Color(0xFF66BB6A),
      _ => const Color(0xFF9E9E9E),
    };
    final label = switch (interview.status) {
      'registration' => '📝 Registration Open',
      'scheduled' => '📋 Scheduled',
      'live' => '🔴 Live Now',
      'completed' => '✅ Completed',
      _ => interview.status,
    };

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildEventInfoCard() {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLight ? t.surface : const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLight ? t.border : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Column(
        children: [
          _infoRow(
            Icons.calendar_today,
            'Date & Time',
            '${formatLongDate(widget.event.date)} at ${formatTime(widget.event.date)}',
          ),
          const SizedBox(height: 14),
          _infoRow(Icons.location_on, 'Venue', widget.event.venue),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isLight ? t.inputBackground : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: isLight ? t.accent : const Color(0xFFD4A017),
            size: 18,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: isLight ? t.secondaryText : Colors.grey,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  color: isLight ? t.primaryText : Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLiveBanner(Interview interview) {
    final activeNames = interview.activeCandidateNames;
    if (activeNames.isEmpty) {
      return const SizedBox.shrink();
    }

    final liveWidgets = <Widget>[];

    for (final entry in activeNames.entries) {
      final panelId = entry.key;
      final name = entry.value;

      String panelName = panelId;
      for (final p in interview.panels) {
        if (p.id == panelId) {
          panelName = p.name;
          break;
        }
      }

      liveWidgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF8B1A1A), Color(0xFFB71C1C)],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFEF5350).withOpacity(0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.circle, color: Colors.redAccent, size: 12),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Currently Interviewing',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Panel: $panelName',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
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

    return Column(children: liveWidgets);
  }

  Widget _buildPhaseContent(Interview interview) {
    return switch (interview.status) {
      'registration' => _buildRegistrationPhase(interview),
      'scheduled' || 'live' || 'completed' => _buildSchedulePhase(interview),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _buildRegistrationPhase(Interview interview) {
    final userId = _currentUser?.uid;
    if (userId == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Registration'),
          const SizedBox(height: 8),
          _infoRow(
            Icons.timer_outlined,
            'Deadline',
            formatLongDate(interview.deadline),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A1A),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.lock_outline,
                  color: Colors.white.withOpacity(0.5),
                  size: 32,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sign in to register for this interview.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Registration'),
        const SizedBox(height: 8),
        _infoRow(
          Icons.timer_outlined,
          'Deadline',
          formatLongDate(interview.deadline),
        ),
        const SizedBox(height: 16),
        StreamBuilder<Registration?>(
          stream: _firestoreService.streamUserRegistration(
            interview.id,
            userId,
            _currentUser?.email,
          ),
          builder: (context, regSnap) {
            final registration = regSnap.data;
            if (registration != null) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A3A1A),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF66BB6A).withOpacity(0.3),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Color(0xFF66BB6A),
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'You are registered!',
                      style: TextStyle(
                        color: Color(0xFF66BB6A),
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              );
            }

            // Check if deadline has passed
            if (interview.deadline.isBefore(DateTime.now())) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF3A1A1A),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'Registration deadline has passed.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFEF5350)),
                ),
              );
            }

            // Show register button(s)
            return Column(
              children: [
                if (interview.registrationType == 'inApp' ||
                    interview.registrationType == 'both')
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _navigateToRegistrationForm(interview),
                      icon: const Icon(Icons.edit_document),
                      label: const Text('REGISTER NOW'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD4A017),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                if (interview.googleFormUrl != null &&
                    interview.googleFormUrl!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _openGoogleForm(interview.googleFormUrl!),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('REGISTER VIA GOOGLE FORM'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFD4A017),
                        side: const BorderSide(color: Color(0xFFD4A017)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildSchedulePhase(Interview interview) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Interview Schedule'),
        const SizedBox(height: 8),
        Text(
          'View the complete schedule with panel assignments and time slots.',
          style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => InterviewScheduleScreen(
                    interview: interview,
                    eventTitle: widget.event.title,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.calendar_month),
            label: const Text('VIEW FULL SCHEDULE'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A2A6B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExecutiveActions(Interview interview) {
    final memberships = context.watch<UserMembershipProvider>();
    final isExec = memberships.isExecutive(widget.event.clubId);
    if (!isExec) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(color: Colors.white12),
        const SizedBox(height: 12),
        _sectionTitle('Executive Controls'),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => InterviewDashboardScreen(
                    interview: interview,
                    event: widget.event,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.dashboard),
            label: const Text('MANAGE INTERVIEW'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B1A1A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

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

  void _navigateToRegistrationForm(Interview interview) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InterviewRegistrationFormScreen(
          interview: interview,
          eventTitle: widget.event.title,
        ),
      ),
    );
  }

  Future<void> _openGoogleForm(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri != null) {
      try {
        final success = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (!success) {
          await launchUrl(uri);
        }
      } catch (e) {
        // If external app failed, try launching with default mode
        try {
          await launchUrl(uri);
        } catch (_) {}
      }
    }
  }
}
