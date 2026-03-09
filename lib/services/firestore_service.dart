import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/club_model.dart';
import '../models/event_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Get user profile
  Future<UserModel?> getUser(String uid) async {
    DocumentSnapshot doc = await _db.collection('users').doc(uid).get();
    if (doc.exists) {
      return UserModel.fromFirestore(doc.data() as Map<String, dynamic>, uid);
    }
    return null;
  }

  // Get clubs the user has joined
  Future<List<Club>> getUserClubs(String uid) async {
    QuerySnapshot memberships = await _db
        .collection('memberships')
        .where('userId', isEqualTo: uid)
        .get();

    List<Club> clubs = [];
    for (var doc in memberships.docs) {
      String clubId = doc['clubId'];
      String role = doc['role'];
      DocumentSnapshot clubDoc = await _db.collection('clubs').doc(clubId).get();
      if (clubDoc.exists) {
        clubs.add(Club.fromFirestore(
          clubDoc.data() as Map<String, dynamic>, clubId, role));
      }
    }
    return clubs;
  }

  // Get upcoming events
  Future<List<Event>> getUpcomingEvents() async {
    QuerySnapshot snapshot = await _db
        .collection('events')
        .where('date', isGreaterThan: Timestamp.now())
        .orderBy('date')
        .get();

    return snapshot.docs.map((doc) =>
      Event.fromFirestore(doc.data() as Map<String, dynamic>, doc.id)
    ).toList();
  }

  // Get events filtered by category
  Future<List<Event>> getEventsByCategory(String category) async {
    QuerySnapshot snapshot = await _db
        .collection('events')
        .where('category', isEqualTo: category)
        .get();

    return snapshot.docs.map((doc) =>
      Event.fromFirestore(doc.data() as Map<String, dynamic>, doc.id)
    ).toList();
  }
}