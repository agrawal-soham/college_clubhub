import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/membership_model.dart';

class MembershipService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<List<MembershipModel>> fetchMembershipsForUser(String uid) async {
    final normalizedUid = uid.trim();
    if (normalizedUid.isEmpty) {
      return const <MembershipModel>[];
    }

    final snapshot = await _db
        .collection('memberships')
        .where('userId', isEqualTo: normalizedUid)
        .get();

    final memberships = snapshot.docs
        .map((doc) => MembershipModel.fromFirestore(doc.data(), doc.id))
        .where((membership) => membership.clubId.trim().isNotEmpty)
        .toList();

    memberships.sort(
      (a, b) => a.clubId.toLowerCase().compareTo(b.clubId.toLowerCase()),
    );
    return memberships;
  }
}
