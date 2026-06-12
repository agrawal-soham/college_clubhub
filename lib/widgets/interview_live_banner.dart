import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../services/notification_service.dart';

/// A persistent banner that shows when an interview is live,
/// displaying who is currently being interviewed.
/// Listens to [NotificationService.liveInterviewNotifier].
class InterviewLiveBanner extends StatefulWidget {
  const InterviewLiveBanner({super.key});

  @override
  State<InterviewLiveBanner> createState() => _InterviewLiveBannerState();
}

class _InterviewLiveBannerState extends State<InterviewLiveBanner> {
  Map<String, String>? _liveData;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    NotificationService.instance.liveInterviewNotifier.addListener(_onUpdate);
    _liveData = NotificationService.instance.liveInterviewNotifier.value;
  }

  @override
  void dispose() {
    NotificationService.instance.liveInterviewNotifier
        .removeListener(_onUpdate);
    super.dispose();
  }

  void _onUpdate() {
    final data = NotificationService.instance.liveInterviewNotifier.value;
    if (mounted) {
      setState(() {
        _liveData = data;
        _dismissed = false; // Reset dismiss on new candidate
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_liveData == null || _dismissed) {
      return const SizedBox.shrink();
    }

    final candidateName = _liveData!['candidateName'] ?? '';
    final panelName = _liveData!['panelName'] ?? '';
    final clubName = _liveData!['clubName'] ?? '';

    if (candidateName.isEmpty) {
      return const SizedBox.shrink();
    }

    return Positioned(
      left: 16,
      right: 16,
      top: MediaQuery.of(context).padding.top + 8,
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF8B1A1A), Color(0xFFB71C1C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFEF5350).withOpacity(0.35),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Pulsing live dot
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Colors.redAccent,
                  shape: BoxShape.circle,
                ),
              )
                  .animate(onPlay: (c) => c.repeat())
                  .fadeIn(duration: 600.ms)
                  .then()
                  .fadeOut(duration: 600.ms),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      clubName.isNotEmpty
                          ? '$clubName — Live Interview'
                          : 'Live Interview',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      candidateName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (panelName.isNotEmpty)
                      Text(
                        'Panel: $panelName',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white60,
                        ),
                      ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => setState(() => _dismissed = true),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  child: Icon(Icons.close,
                      color: Colors.white.withOpacity(0.6), size: 18),
                ),
              ),
            ],
          ),
        ).animate().slideY(begin: -1, duration: 400.ms, curve: Curves.easeOut),
      ),
    );
  }
}
