import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/club_model.dart';
import '../models/event_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  FirebaseFirestore? get _db =>
      Firebase.apps.isEmpty ? null : FirebaseFirestore.instance;

  // Get user profile
  Future<UserModel?> getUser(String uid) async {
    final db = _db;
    if (db == null) {
      return null;
    }

    final DocumentSnapshot<Map<String, dynamic>> doc =
        await db.collection('users').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return UserModel.fromFirestore(doc.data()!, uid);
    }
    return null;
  }

  // Get clubs the user has joined
  Future<List<Club>> getUserClubs(String uid) async {
    final db = _db;
    if (db == null) {
      return <Club>[];
    }

    final QuerySnapshot<Map<String, dynamic>> memberships = await db
        .collection('memberships')
        .where('userId', isEqualTo: uid)
        .get();

    final List<Club> clubs = <Club>[];
    for (final doc in memberships.docs) {
      final data = doc.data();
      final String clubId = data['clubId'] as String? ?? '';
      final String role = data['role'] as String? ?? 'Member';
      final DocumentSnapshot<Map<String, dynamic>> clubDoc =
          await db.collection('clubs').doc(clubId).get();
      if (clubDoc.exists) {
        final clubData = clubDoc.data();
        if (clubData != null) {
          clubs.add(Club.fromFirestore(clubData, clubId, role));
        }
      }
    }
    return clubs;
  }

  // Get upcoming events
  Future<List<Event>> getUpcomingEvents() async {
    final db = _db;
    if (db == null) {
      return <Event>[];
    }

    final QuerySnapshot<Map<String, dynamic>> snapshot =
        await db.collection('events').get();
    final now = DateTime.now();
    final events = snapshot.docs
        .map((doc) => Event.fromFirestore(doc.data(), doc.id))
        .where((event) => event.date.isAfter(now))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    return events;
  }

  // Get events filtered by category
  Future<List<Event>> getEventsByCategory(String category) async {
    final db = _db;
    if (db == null) {
      return <Event>[];
    }

    final QuerySnapshot<Map<String, dynamic>> snapshot =
        await db.collection('events').get();
    final events = snapshot.docs
        .map((doc) => Event.fromFirestore(doc.data(), doc.id))
        .where((event) => category == 'All' || event.category == category)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    return events;
  }

  Future<List<Map<String, dynamic>>> getAnnouncements() async {
    final db = _db;
    if (db == null) {
      return <Map<String, dynamic>>[];
    }

    final QuerySnapshot<Map<String, dynamic>> snapshot =
        await db.collection('announcements').get();
    final notices = snapshot.docs
        .map((doc) => <String, dynamic>{'id': doc.id, ...doc.data()})
        .toList()
      ..sort((a, b) {
        final aTime = _readTimestamp(a['createdAt']);
        final bTime = _readTimestamp(b['createdAt']);
        return bTime.compareTo(aTime);
      });
    return notices;
  }

  // Join a club
  Future<void> joinClub(String userId, String clubId) async {
    final db = _db;
    if (db == null) {
      return;
    }

    final membershipId = '${userId}_$clubId';
    final membershipRef = db.collection('memberships').doc(membershipId);
    final clubRef = db.collection('clubs').doc(clubId);

    await db.runTransaction((transaction) async {
      final clubSnapshot = await transaction.get(clubRef);
      final currentCount =
          clubSnapshot.data()?['memberCount'] as int? ?? 0;
      transaction.set(membershipRef, <String, dynamic>{
        'userId': userId,
        'clubId': clubId,
        'role': 'Member',
        'joinedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(clubRef, <String, dynamic>{
        'memberCount': currentCount + 1,
      });
    });

    _notifyRevision();
  }

  // Leave a club
  Future<void> leaveClub(String userId, String clubId) async {
    final db = _db;
    if (db == null) {
      return;
    }

    final membershipId = '${userId}_$clubId';
    final membershipRef = db.collection('memberships').doc(membershipId);
    final clubRef = db.collection('clubs').doc(clubId);

    await db.runTransaction((transaction) async {
      final clubSnapshot = await transaction.get(clubRef);
      final currentCount =
          clubSnapshot.data()?['memberCount'] as int? ?? 0;
      transaction.delete(membershipRef);
      transaction.update(clubRef, <String, dynamic>{
        'memberCount': currentCount > 0 ? currentCount - 1 : 0,
      });
    });

    _notifyRevision();
  }

  Future<bool> isUserMemberOfClub(String userId, String clubId) async {
    final db = _db;
    if (db == null) {
      return false;
    }

    final membershipId = '${userId}_$clubId';
    final doc = await db.collection('memberships').doc(membershipId).get();
    return doc.exists;
  }

  Future<void> toggleMembership(String userId, Club club) async {
    final joined = await isUserMemberOfClub(userId, club.id);
    if (joined) {
      await leaveClub(userId, club.id);
      return;
    }

    await joinClub(userId, club.id);
  }

  // Get all clubs (for club_screen.dart browse view)
  Future<List<Club>> getAllClubs() async {
    final db = _db;
    if (db == null) {
      return <Club>[];
    }

    final QuerySnapshot<Map<String, dynamic>> snapshot =
        await db.collection('clubs').get();
    return snapshot.docs
        .map((doc) => Club.fromFirestore(doc.data(), doc.id, 'Open'))
        .toList();
  }

  DateTime _readTimestamp(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  void _notifyRevision() {
    revision.value++;
  }
}
