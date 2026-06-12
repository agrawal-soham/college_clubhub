import 'package:cloud_firestore/cloud_firestore.dart';
import '../event_model.dart';

class CreateEventRequest {
  final String title;
  final String clubId;
  final String clubName;
  final DateTime date;
  final String venue;
  final String description;
  final String tag;
  final int accentColorValue;
  final EventType type;
  final EventStatus status;
  final String? bannerUrl;

  const CreateEventRequest({
    required this.title,
    required this.clubId,
    required this.clubName,
    required this.date,
    required this.venue,
    required this.description,
    required this.tag,
    required this.accentColorValue,
    this.type = EventType.general,
    this.status = EventStatus.upcoming,
    this.bannerUrl,
  });

  Map<String, dynamic> toFirestore(String actorUid) {
    return {
      'title': title.trim(),
      'clubId': clubId.trim(),
      'clubName': clubName.trim(),
      'date': Timestamp.fromDate(date),
      'venue': venue.trim(),
      'description': description.trim(),
      'tag': tag.trim(),
      'accentColor': accentColorValue,
      'type': type.name,
      'status': status.name,
      if (bannerUrl != null) 'bannerUrl': bannerUrl,
      'createdBy': actorUid.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
