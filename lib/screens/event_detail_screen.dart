import 'package:flutter/material.dart';

import '../models/event_model.dart';
import '../utils/app_formatters.dart';
import '../utils/theme.dart';
import 'interview_detail_screen.dart';

class EventDetailScreen extends StatefulWidget {
  final Event event;

  const EventDetailScreen({super.key, required this.event});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late Event _event;

  @override
  void initState() {
    super.initState();
    _event = widget.event;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Scaffold(
      backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: isLight ? t.background : Colors.transparent,
        foregroundColor: isLight ? t.primaryText : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isLight ? t.primaryText : Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (isLight ? t.accent : const Color(0xFFD4A017))
                      .withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _event.tag,
                  style: const TextStyle(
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
                _event.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: isLight ? t.primaryText : Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'Organized by ${_event.clubName}',
                style: TextStyle(
                  fontSize: 14,
                  color: isLight
                      ? t.secondaryText
                      : Colors.white.withOpacity(0.7),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Container(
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
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isLight
                              ? t.inputBackground
                              : Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.calendar_today,
                          color: isLight ? t.accent : const Color(0xFFD4A017),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Date & Time',
                              style: TextStyle(
                                fontSize: 12,
                                color: isLight ? t.secondaryText : Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${formatLongDate(_event.date)} at ${formatTime(_event.date)}',
                              style: TextStyle(
                                fontSize: 14,
                                color: isLight ? t.primaryText : Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isLight
                              ? t.inputBackground
                              : Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.location_on,
                          color: isLight ? t.accent : const Color(0xFFD4A017),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Venue',
                              style: TextStyle(
                                fontSize: 12,
                                color: isLight ? t.secondaryText : Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _event.venue,
                              style: TextStyle(
                                fontSize: 14,
                                color: isLight ? t.primaryText : Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'About Event',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isLight ? t.primaryText : Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _event.description.trim().isEmpty
                  ? 'No description provided for this event.'
                  : _event.description,
              style: TextStyle(
                fontSize: 14,
                color: isLight
                    ? t.secondaryText
                    : Colors.white.withOpacity(0.75),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),

            // Interview button — only for interview-type events
            if (_event.type == EventType.interview) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => InterviewDetailScreen(event: _event),
                      ),
                    );
                  },
                  icon: const Icon(Icons.assignment),
                  label: const Text('VIEW INTERVIEW DETAILS'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isLight
                        ? t.accent
                        : const Color(0xFF1A2A6B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}
