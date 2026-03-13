import 'package:cloud_firestore/cloud_firestore.dart';

class Event {
  final String id;
  final String title;
  final String emoji;
  final String clubId;
  final String clubName;
  final DateTime date;
  final String venue;

  Event({
    required this.id,
    required this.title,
    required this.emoji,
    required this.clubId,
    required this.clubName,
    required this.date,
    required this.venue,
  });

  factory Event.fromFirestore(Map<String, dynamic> data, String id) {
    final dynamic rawDate = data['date'];
    DateTime parsedDate;
    if (rawDate is DateTime) {
      parsedDate = rawDate;
    } else if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else {
      parsedDate = DateTime.fromMillisecondsSinceEpoch(0);
    }

    return Event(
      id: id,
      title: data['title'] ?? '',
      emoji: data['emoji'] ?? '',
      clubId: data['clubId'] ?? '',
      clubName: data['clubName'] ?? '',
      date: parsedDate,
      venue: data['venue'] ?? '',
    );
  }
}
