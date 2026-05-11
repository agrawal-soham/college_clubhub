import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../utils/app_formatters.dart';

enum AnnouncementVisibility { allUsers, clubMembersOnly }

class Announcement {
  final String id;
  final String clubId;
  final String clubName;
  final String emoji;
  final String message;
  final String link;
  final String scanner;
  final AnnouncementVisibility visibility;
  final String tag;
  final DateTime createdAt;
  final Color tagColor;

  const Announcement({
    required this.id,
    required this.clubId,
    required this.clubName,
    required this.emoji,
    required this.message,
    required this.link,
    required this.scanner,
    required this.visibility,
    required this.tag,
    required this.createdAt,
    required this.tagColor,
  });

  factory Announcement.fromFirestore(Map<String, dynamic> data, String id) {
    return Announcement(
      id: id,
      clubId: data['clubId']?.toString() ?? '',
      clubName: data['clubName']?.toString() ?? data['club']?.toString() ?? '',
      emoji: data['emoji']?.toString() ?? '!',
      message: data['message']?.toString() ?? '',
      link: data['link']?.toString() ?? data['url']?.toString() ?? '',
      scanner:
          data['scanner']?.toString() ?? data['scannerLink']?.toString() ?? '',
      visibility: _parseVisibility(data['visibility']),
      tag: data['tag']?.toString() ?? 'Update',
      createdAt: _parseDate(
        data['createdAt'] ?? data['timestamp'] ?? data['date'],
      ),
      tagColor: parseColor(
        data['tagColor'] ?? data['color'],
        fallback: const Color(0xFFD4A017),
      ),
    );
  }

  String get relativeTime => formatRelativeTime(createdAt);

  bool get isClubMembersOnly =>
      visibility == AnnouncementVisibility.clubMembersOnly;

  static DateTime _parseDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  static AnnouncementVisibility _parseVisibility(dynamic value) {
    final normalized = value?.toString().trim().toLowerCase() ?? '';
    if (normalized == 'club_members' || normalized == 'clubmembersonly') {
      return AnnouncementVisibility.clubMembersOnly;
    }
    return AnnouncementVisibility.allUsers;
  }
}
