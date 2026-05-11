import 'package:cloud_firestore/cloud_firestore.dart';

class CreateAnnouncementRequest {
  final String clubId;
  final String clubName;
  final String emoji;
  final String message;
  final String link;
  final String scanner;
  final String visibility;
  final String tag;
  final int tagColorValue;

  const CreateAnnouncementRequest({
    required this.clubId,
    required this.clubName,
    required this.emoji,
    required this.message,
    required this.link,
    required this.scanner,
    required this.visibility,
    required this.tag,
    required this.tagColorValue,
  });

  Map<String, dynamic> toFirestore(String actorUid) {
    return {
      'clubId': clubId.trim(),
      'clubName': clubName.trim(),
      'emoji': emoji.trim(),
      'message': message.trim(),
      'link': link.trim(),
      'scanner': scanner.trim(),
      'visibility': visibility.trim(),
      'tag': tag.trim(),
      'tagColor': tagColorValue,
      'createdBy': actorUid.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
