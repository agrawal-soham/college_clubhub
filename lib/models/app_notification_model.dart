import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/app_formatters.dart';

enum NotificationAudience { all, clubMembers, clubExecutives, direct }

class AppNotificationItem {
  final String id;
  final String title;
  final String body;
  final NotificationAudience audience;
  final String? clubId;
  final String clubName;
  final String? recipientUid;
  final String screen;
  final String sourceType;
  final String sourceId;
  final DateTime createdAt;

  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.audience,
    required this.clubId,
    required this.clubName,
    required this.recipientUid,
    required this.screen,
    required this.sourceType,
    required this.sourceId,
    required this.createdAt,
  });

  Map<String, dynamic> toNavigationData() {
    return <String, dynamic>{
      'screen': screen,
      if (clubId != null && clubId!.isNotEmpty) 'clubId': clubId,
      if (sourceId.isNotEmpty && screen == 'interview_call')
        'interviewId': sourceId,
    };
  }

  factory AppNotificationItem.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    return AppNotificationItem(
      id: id,
      title: data['title']?.toString() ?? 'Update',
      body: data['body']?.toString() ?? '',
      audience: _parseAudience(data['audience']),
      clubId: data['clubId']?.toString(),
      clubName: data['clubName']?.toString() ?? '',
      recipientUid: data['recipientUid']?.toString(),
      screen: data['screen']?.toString() ?? '',
      sourceType: data['sourceType']?.toString() ?? '',
      sourceId: data['sourceId']?.toString() ?? '',
      createdAt: _parseDate(data['createdAt']),
    );
  }

  String get relativeTime => formatRelativeTime(createdAt);

  static NotificationAudience _parseAudience(dynamic value) {
    final normalized = value?.toString().trim().toLowerCase() ?? '';
    return switch (normalized) {
      'club_members' => NotificationAudience.clubMembers,
      'club_executives' => NotificationAudience.clubExecutives,
      'direct' => NotificationAudience.direct,
      _ => NotificationAudience.all,
    };
  }

  static DateTime _parseDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
