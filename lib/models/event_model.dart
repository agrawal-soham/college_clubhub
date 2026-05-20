import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../utils/app_formatters.dart';

class Event {
  final String id;
  final String title;
  final String emoji;
  final String clubId;
  final String clubName;
  final DateTime date;
  final String venue;
  final String description;
  final String tag;
  final Color accentColor;

  const Event({
    required this.id,
    required this.title,
    required this.emoji,
    required this.clubId,
    required this.clubName,
    required this.date,
    required this.venue,
    required this.description,
    required this.tag,
    required this.accentColor,
  });

  Event copyWith({
    String? tag,
  }) {
    return Event(
      id: id,
      title: title,
      emoji: emoji,
      clubId: clubId,
      clubName: clubName,
      date: date,
      venue: venue,
      description: description,
      tag: tag ?? this.tag,
      accentColor: accentColor,
    );
  }

  factory Event.fromFirestore(Map<String, dynamic> data, String id) {
    return Event(
      id: id,
      title: data['title']?.toString() ?? '',
      emoji: data['emoji']?.toString() ?? '*',
      clubId: data['clubId']?.toString() ?? '',
      clubName: data['clubName']?.toString() ?? data['club']?.toString() ?? '',
      date: _parseDate(data['date']),
      venue: data['venue']?.toString() ?? data['location']?.toString() ?? '',
      description: data['description']?.toString() ?? '',
      tag:
          data['tag']?.toString() ??
          data['type']?.toString() ??
          data['category']?.toString() ??
          'Event',
      accentColor: parseColor(
        data['accentColor'] ?? data['color'],
        fallback: const Color(0xFF1A2A6B),
      ),
    );
  }

  bool get isPast => date.isBefore(DateTime.now());

  String get shortDate => formatShortDate(date);

  String get longDate => formatLongDate(date);

  String get timeLabel => formatTime(date);

  static DateTime _parseDate(dynamic rawDate) {
    if (rawDate is DateTime) {
      return rawDate;
    }
    if (rawDate is Timestamp) {
      return rawDate.toDate();
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
