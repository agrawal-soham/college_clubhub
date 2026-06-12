import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../utils/app_formatters.dart';

enum EventType { general, interview }

enum EventStatus { upcoming, live, completed }

class Event {
  final String id;
  final String title;
  final String clubId;
  final String clubName;
  final DateTime date;
  final String venue;
  final String description;
  final String tag;
  final Color accentColor;
  final EventType type;
  final EventStatus status;
  final String? bannerUrl;

  const Event({
    required this.id,
    required this.title,
    required this.clubId,
    required this.clubName,
    required this.date,
    required this.venue,
    required this.description,
    required this.tag,
    required this.accentColor,
    this.type = EventType.general,
    this.status = EventStatus.upcoming,
    this.bannerUrl,
  });

  Event copyWith({
    String? tag,
    EventType? type,
    EventStatus? status,
    String? bannerUrl,
  }) {
    return Event(
      id: id,
      title: title,
      clubId: clubId,
      clubName: clubName,
      date: date,
      venue: venue,
      description: description,
      tag: tag ?? this.tag,
      accentColor: accentColor,
      type: type ?? this.type,
      status: status ?? this.status,
      bannerUrl: bannerUrl ?? this.bannerUrl,
    );
  }

  factory Event.fromFirestore(Map<String, dynamic> data, String id) {
    return Event(
      id: id,
      title: data['title']?.toString() ?? '',
      clubId: data['clubId']?.toString() ?? '',
      clubName: data['clubName']?.toString() ?? data['club']?.toString() ?? '',
      date: _parseDate(data['date']),
      venue: data['venue']?.toString() ?? data['location']?.toString() ?? '',
      description: data['description']?.toString() ?? '',
      tag: data['tag']?.toString() ?? 'Event',
      accentColor: parseColor(
        data['accentColor'] ?? data['color'],
        fallback: const Color(0xFF1A2A6B),
      ),
      type: _parseType(data['type']),
      status: _parseStatus(data['status']),
      bannerUrl: data['bannerUrl']?.toString(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'clubId': clubId,
      'clubName': clubName,
      'date': Timestamp.fromDate(date),
      'venue': venue,
      'description': description,
      'tag': tag,
      'accentColor': accentColor.value,
      'type': type.name,
      'status': status.name,
      if (bannerUrl != null) 'bannerUrl': bannerUrl,
    };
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

  static EventType _parseType(dynamic type) {
    if (type == 'interview') return EventType.interview;
    return EventType.general;
  }

  static EventStatus _parseStatus(dynamic status) {
    if (status == 'live') return EventStatus.live;
    if (status == 'completed') return EventStatus.completed;
    return EventStatus.upcoming;
  }
}
