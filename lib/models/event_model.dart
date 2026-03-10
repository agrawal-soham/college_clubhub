import 'package:cloud_firestore/cloud_firestore.dart';

class Event {
  final String id;
  final String title;
  final String emoji;
  final String clubId;
  final String clubName;
  final String category;
  final DateTime date;
  final String venue;
  final String description;

  const Event({
    required this.id,
    required this.title,
    required this.emoji,
    required this.clubId,
    required this.clubName,
    required this.category,
    required this.date,
    required this.venue,
    required this.description,
  });

  factory Event.fromMap(Map<String, dynamic> data, String id) {
    final rawDate = data['date'];
    return Event(
      id: id,
      title: data['title'] ?? '',
      emoji: data['emoji'] ?? '',
      clubId: data['clubId'] ?? '',
      clubName: data['clubName'] ?? '',
      category: data['category'] ?? '',
      date: rawDate is Timestamp
          ? rawDate.toDate()
          : rawDate is DateTime
              ? rawDate
              : rawDate is String
                  ? DateTime.tryParse(rawDate) ?? DateTime.now()
                  : DateTime.now(),
      venue: data['venue'] ?? '',
      description: data['description'] ?? '',
    );
  }

  factory Event.fromFirestore(Map<String, dynamic> data, String id) {
    return Event.fromMap(data, id);
  }
}
