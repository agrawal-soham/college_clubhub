import 'package:cloud_firestore/cloud_firestore.dart';

class JoinClubRequest {
  final String clubId;
  final String role;

  const JoinClubRequest({required this.clubId, this.role = 'Member'});

  Map<String, dynamic> toMembershipFirestore({required String actorUid}) {
    return {
      'userId': actorUid.trim(),
      'clubId': clubId.trim(),
      'role': role.trim(),
      'joinedAt': FieldValue.serverTimestamp(),
    };
  }
}
