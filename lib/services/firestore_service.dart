import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/announcement_model.dart';
import '../models/club_detail_model.dart';
import '../models/club_member_model.dart';
import '../models/club_model.dart';
import '../models/event_model.dart';
import '../models/home_data_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<UserModel?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists) {
      return UserModel.fromFirestore(doc.data() as Map<String, dynamic>, uid);
    }
    return null;
  }

  Stream<UserModel?> streamUser(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) {
        return null;
      }

      return UserModel.fromFirestore(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    });
  }

  Future<void> saveUser(UserModel user) async {
    await _db
        .collection('users')
        .doc(user.uid)
        .set(user.toMap(), SetOptions(merge: true));
  }

  Future<Club?> getClubById(String clubId) async {
    final doc = await _db.collection('clubs').doc(clubId).get();
    if (!doc.exists) {
      return null;
    }

    return Club.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
  }

  Future<List<Club>> getAllClubs() async {
    final snapshot = await _db.collection('clubs').get();
    final clubs = snapshot.docs
        .map((doc) => Club.fromFirestore(doc.data(), doc.id))
        .toList();
    clubs.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return clubs;
  }

  Future<List<Club>> getUserClubs(String uid) async {
    final memberships = await _db
        .collection('memberships')
        .where('userId', isEqualTo: uid)
        .get();

    if (memberships.docs.isEmpty) {
      return [];
    }

    final rolesByClubId = <String, String>{};
    final clubIds = <String>[];

    for (final doc in memberships.docs) {
      final data = doc.data();
      final clubId = data['clubId']?.toString() ?? '';
      if (clubId.isEmpty) {
        continue;
      }

      rolesByClubId[clubId] = data['role']?.toString() ?? 'Member';
      clubIds.add(clubId);
    }

    final clubs = <Club>[];
    for (final chunk in _chunk(clubIds.toSet().toList(), 10)) {
      final snapshot = await _db
          .collection('clubs')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();

      clubs.addAll(
        snapshot.docs.map(
          (doc) => Club.fromFirestore(
            doc.data(),
            doc.id,
            role: rolesByClubId[doc.id] ?? 'Member',
          ),
        ),
      );
    }

    clubs.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return clubs;
  }

  Future<List<ClubMember>> getClubMembers(String clubId) async {
    final snapshot = await _db
        .collection('clubs')
        .doc(clubId)
        .collection('members')
        .get();

    final members = snapshot.docs
        .map((doc) => ClubMember.fromFirestore(doc.data(), doc.id))
        .toList();
    members.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return members;
  }

  Future<List<Event>> getUpcomingEvents({
    String? clubId,
    int limit = 20,
  }) async {
    final events = await _fetchEvents(clubId: clubId);
    final upcoming = events.where((event) => !event.isPast).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    if (upcoming.length > limit) {
      return upcoming.take(limit).toList();
    }

    return upcoming;
  }

  Future<List<Event>> getPastEvents({String? clubId, int limit = 20}) async {
    final events = await _fetchEvents(clubId: clubId);
    final past = events.where((event) => event.isPast).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    if (past.length > limit) {
      return past.take(limit).toList();
    }

    return past;
  }

  Future<List<Announcement>> getAnnouncements({int limit = 20}) async {
    final snapshot = await _db.collection('announcements').get();
    final announcements = snapshot.docs
        .map((doc) => Announcement.fromFirestore(doc.data(), doc.id))
        .toList();
    announcements.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (announcements.length > limit) {
      return announcements.take(limit).toList();
    }

    return announcements;
  }

  Future<HomeData> getHomeData(String uid) async {
    final results = await Future.wait<dynamic>([
      getUserClubs(uid),
      getUpcomingEvents(limit: 10),
      getAnnouncements(limit: 10),
    ]);

    return HomeData(
      joinedClubs: results[0] as List<Club>,
      upcomingEvents: results[1] as List<Event>,
      announcements: results[2] as List<Announcement>,
    );
  }

  Future<ClubDetailData> getClubDetail(Club baseClub) async {
    final results = await Future.wait<dynamic>([
      getClubById(baseClub.id),
      getClubMembers(baseClub.id),
      getUpcomingEvents(clubId: baseClub.id, limit: 20),
      getPastEvents(clubId: baseClub.id, limit: 20),
    ]);

    return ClubDetailData(
      club: (results[0] as Club?) ?? baseClub,
      members: results[1] as List<ClubMember>,
      upcomingEvents: results[2] as List<Event>,
      pastEvents: results[3] as List<Event>,
    );
  }

  Future<List<Event>> _fetchEvents({String? clubId}) async {
    Query<Map<String, dynamic>> query = _db.collection('events');
    if (clubId != null && clubId.isNotEmpty) {
      query = query.where('clubId', isEqualTo: clubId);
    }

    final snapshot = await query.get();
    final events = snapshot.docs
        .map((doc) => Event.fromFirestore(doc.data(), doc.id))
        .where((event) => event.title.trim().isNotEmpty)
        .toList();
    events.sort((a, b) => a.date.compareTo(b.date));
    return events;
  }

  List<List<String>> _chunk(List<String> values, int size) {
    final chunks = <List<String>>[];
    for (var index = 0; index < values.length; index += size) {
      final end = (index + size < values.length) ? index + size : values.length;
      chunks.add(values.sublist(index, end));
    }
    return chunks;
  }
}
