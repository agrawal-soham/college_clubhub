import 'package:cloud_firestore/cloud_firestore.dart';

class CreateEventRequest {
  final String title;
  final String emoji;
  final String clubId;
  final String clubName;
  final DateTime date;
  final String venue;
  final String description;
  final String tag;
  final int accentColorValue;

  const CreateEventRequest({
    required this.title,
    required this.emoji,
    required this.clubId,
    required this.clubName,
    required this.date,
    required this.venue,
    required this.description,
    required this.tag,
    required this.accentColorValue,
  });

  Map<String, dynamic> toFirestore(String actorUid) {
    return {
      'title': title.trim(),
      'emoji': emoji.trim(),
      'clubId': clubId.trim(),
      'clubName': clubName.trim(),
      'date': Timestamp.fromDate(date),
      'venue': venue.trim(),
      'description': description.trim(),
      'tag': tag.trim(),
      'accentColor': accentColorValue,
      'createdBy': actorUid.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
