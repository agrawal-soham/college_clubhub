import 'package:flutter/material.dart';

import '../models/app_notification_model.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../utils/theme.dart';

class NotificationFeedList extends StatelessWidget {
  const NotificationFeedList({
    super.key,
    required this.userId,
    required this.clubRoles,
    this.limit = 25,
    this.shrinkWrap = false,
    this.physics,
    this.padding,
    this.emptyMessage = 'No notifications yet.',
  });

  final String userId;
  final Map<String, String> clubRoles;
  final int limit;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final EdgeInsetsGeometry? padding;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final service = FirestoreService();
    final t = context.appTokens;
    final isLight = context.isLightMode;

    return StreamBuilder<List<AppNotificationItem>>(
      stream: service.streamLatestNotifications(
        userId: userId,
        clubRoles: clubRoles,
        limit: limit,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFD4A017)),
          );
        }

        if (snapshot.hasError) {
          return _NotificationEmptyState(
            icon: Icons.error_outline,
            title: 'Notifications unavailable',
            message: 'We could not load your notification feed.',
            isLight: isLight,
            tokens: t,
          );
        }

        final notifications = snapshot.data ?? <AppNotificationItem>[];
        if (notifications.isEmpty) {
          return _NotificationEmptyState(
            icon: Icons.notifications_none_outlined,
            title: 'Nothing here yet',
            message: emptyMessage,
            isLight: isLight,
            tokens: t,
          );
        }

        final list = ListView.separated(
          shrinkWrap: shrinkWrap,
          physics: physics,
          padding: padding,
          itemCount: notifications.length,
          separatorBuilder: (context, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final notification = notifications[index];
            return _NotificationTile(notification: notification);
          },
        );

        return list;
      },
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification});

  final AppNotificationItem notification;

  @override
  Widget build(BuildContext context) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    final icon = _resolveIcon(notification.screen);
    final iconColor = _resolveIconColor(notification.screen, isLight);
    final clubLabel = notification.clubName.trim();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          NotificationService.instance.handleTapNavigation(
            context,
            notification.toNavigationData(),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isLight ? t.surface : const Color(0xFF171717),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isLight ? t.border : Colors.white.withOpacity(0.08),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(isLight ? 0.14 : 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              color: isLight ? t.primaryText : Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          notification.relativeTime,
                          style: TextStyle(
                            color: isLight
                                ? t.secondaryText
                                : Colors.white.withOpacity(0.45),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      notification.body,
                      style: TextStyle(
                        color: isLight
                            ? t.secondaryText
                            : Colors.white.withOpacity(0.6),
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                    if (clubLabel.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isLight
                              ? t.inputBackground
                              : Colors.white.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          clubLabel,
                          style: TextStyle(
                            color: isLight
                                ? t.primaryText
                                : Colors.white.withOpacity(0.7),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _resolveIcon(String screen) {
    return switch (screen) {
      'events' => Icons.event_outlined,
      'notices' => Icons.campaign_outlined,
      'club_settings' => Icons.admin_panel_settings_outlined,
      'interview_call' => Icons.person_search_outlined,
      'interview' || 'interview_live' => Icons.work_outline,
      _ => Icons.notifications_none_outlined,
    };
  }

  Color _resolveIconColor(String screen, bool isLight) {
    return switch (screen) {
      'events' => const Color(0xFF4C8BF5),
      'notices' => isLight ? const Color(0xFF8B5A00) : const Color(0xFFD4A017),
      'club_settings' => const Color(0xFF7C5CFF),
      'interview_call' => const Color(0xFF2BB673),
      'interview' || 'interview_live' => const Color(0xFFEF5350),
      _ => isLight ? const Color(0xFF6B7280) : Colors.white70,
    };
  }
}

class _NotificationEmptyState extends StatelessWidget {
  const _NotificationEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    required this.isLight,
    required this.tokens,
  });

  final IconData icon;
  final String title;
  final String message;
  final bool isLight;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
      decoration: BoxDecoration(
        color: isLight ? tokens.surface : const Color(0xFF171717),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isLight ? tokens.border : Colors.white.withOpacity(0.08),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 34,
            color: isLight ? tokens.accent : const Color(0xFFD4A017),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isLight ? tokens.primaryText : Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isLight
                  ? tokens.secondaryText
                  : Colors.white.withOpacity(0.55),
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
