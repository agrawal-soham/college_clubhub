import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/announcement_model.dart';
import '../models/club_detail_model.dart';
import '../models/club_member_model.dart';
import '../models/club_model.dart';
import '../models/app_notification_model.dart';
import '../models/event_model.dart';
import '../models/home_data_model.dart';
import '../models/join_request_model.dart';
import '../models/requests/create_announcement_request.dart';
import '../models/requests/create_club_request.dart';
import '../models/requests/create_event_request.dart';
import '../models/requests/join_club_request.dart';
import '../models/user_model.dart';
import '../models/interview_model.dart';
import '../models/registration_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const int _maxTitleLength = 80;
  static const int _maxTaglineLength = 120;
  static const int _maxVenueLength = 120;
  static const int _maxMessageLength = 500;
  static const int _maxDescriptionLength = 2000;
  static const Set<String> _allowedMembershipRoles = <String>{
    'Member',
    'Executive',
  };
  static const Set<String> _allowedAnnouncementVisibility = <String>{
    'all',
    'club_members',
  };
  static const String _eventTagAll = 'All';
  static const String _eventTagTechnical = 'Technical';
  static const String _eventTagCultural = 'Cultural';
  static const String _eventTagStudentWelfare = 'Student Welfare';
  static const String _eventTagOthers = 'Others';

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

  Stream<List<AppNotificationItem>> streamLatestNotifications({
    required String userId,
    required Map<String, String> clubRoles,
    int limit = 25,
  }) {
    final normalizedUserId = userId.trim();
    if (normalizedUserId.isEmpty) {
      return Stream.value(const <AppNotificationItem>[]);
    }

    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    final thirtyDaysAgoTimestamp = Timestamp.fromDate(thirtyDaysAgo);

    return _db
        .collection('notifications')
        .where('createdAt', isGreaterThanOrEqualTo: thirtyDaysAgoTimestamp)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map(
                (doc) => AppNotificationItem.fromFirestore(doc.data(), doc.id),
              )
              .where(
                (notification) => _notificationMatches(
                  notification,
                  userId: normalizedUserId,
                  clubRoles: clubRoles,
                ),
              )
              .toList(growable: false);
        });
  }

  bool _notificationMatches(
    AppNotificationItem notification, {
    required String userId,
    required Map<String, String> clubRoles,
  }) {
    return switch (notification.audience) {
      NotificationAudience.all => true,
      NotificationAudience.direct =>
        notification.recipientUid?.trim() == userId,
      NotificationAudience.clubMembers =>
        notification.clubId != null &&
            clubRoles.containsKey(notification.clubId),
      NotificationAudience.clubExecutives =>
        notification.clubId != null &&
            clubRoles[notification.clubId]?.trim().toLowerCase() == 'executive',
    };
  }

  Future<void> saveUser(UserModel user, {bool isCreate = false}) async {
    final data = user.toMap();
    if (isCreate) {
      data['joinedAt'] = FieldValue.serverTimestamp();
    }
    await _db
        .collection('users')
        .doc(user.uid)
        .set(data, SetOptions(merge: true));
  }

  Future<String> createEvent({
    required String actorUid,
    required CreateEventRequest request,
  }) async {
    final normalizedActorUid = _requireTrimmedValue(
      actorUid,
      fieldName: 'actorUid',
    );
    final title = _requireTrimmedValue(request.title, fieldName: 'title');
    final clubId = _requireTrimmedValue(request.clubId, fieldName: 'clubId');
    final clubName = _requireTrimmedValue(
      request.clubName,
      fieldName: 'clubName',
    );
    final venue = _requireTrimmedValue(request.venue, fieldName: 'venue');
    final fallbackTag = _requireTrimmedValue(request.tag, fieldName: 'tag');
    final tag = await _resolveClubEventTag(
      clubId: clubId,
      fallbackTag: fallbackTag,
    );
    final description = request.description.trim();

    _validateMaxLength(title, fieldName: 'title', maxLength: _maxTitleLength);
    _validateMaxLength(venue, fieldName: 'venue', maxLength: _maxVenueLength);
    _validateMaxLength(
      description,
      fieldName: 'description',
      maxLength: _maxDescriptionLength,
    );
    _validateDate(request.date, fieldName: 'date');

    final docRef = await _db
        .collection('events')
        .add(
          _buildEventWriteData(
            actorUid: normalizedActorUid,
            title: title,
            clubId: clubId,
            clubName: clubName,
            date: request.date,
            venue: venue,
            description: description,
            tag: tag,
            accentColorValue: request.accentColorValue,
            type: request.type,
            status: request.status,
            bannerUrl: request.bannerUrl,
          ),
        );

    return docRef.id;
  }

  Future<void> updateEvent({
    required String actorUid,
    required String eventId,
    required CreateEventRequest request,
  }) async {
    final normalizedActorUid = _requireTrimmedValue(
      actorUid,
      fieldName: 'actorUid',
    );
    final normalizedEventId = _requireTrimmedValue(
      eventId,
      fieldName: 'eventId',
    );
    final title = _requireTrimmedValue(request.title, fieldName: 'title');
    final clubId = _requireTrimmedValue(request.clubId, fieldName: 'clubId');
    final clubName = _requireTrimmedValue(
      request.clubName,
      fieldName: 'clubName',
    );
    final venue = _requireTrimmedValue(request.venue, fieldName: 'venue');
    final fallbackTag = _requireTrimmedValue(request.tag, fieldName: 'tag');
    final tag = await _resolveClubEventTag(
      clubId: clubId,
      fallbackTag: fallbackTag,
    );
    final description = request.description.trim();

    _validateMaxLength(title, fieldName: 'title', maxLength: _maxTitleLength);
    _validateMaxLength(venue, fieldName: 'venue', maxLength: _maxVenueLength);
    _validateMaxLength(
      description,
      fieldName: 'description',
      maxLength: _maxDescriptionLength,
    );
    _validateDate(request.date, fieldName: 'date');

    await _db
        .collection('events')
        .doc(normalizedEventId)
        .update(
          _buildEventUpdateData(
            actorUid: normalizedActorUid,
            title: title,
            clubId: clubId,
            clubName: clubName,
            date: request.date,
            venue: venue,
            description: description,
            tag: tag,
            accentColorValue: request.accentColorValue,
            type: request.type,
            status: request.status,
            bannerUrl: request.bannerUrl,
          ),
        );
  }

  Future<void> deleteEvent({required String eventId}) async {
    final normalizedEventId = _requireTrimmedValue(
      eventId,
      fieldName: 'eventId',
    );

    // Also delete associated interview if it exists
    final batch = _db.batch();
    batch.delete(_db.collection('events').doc(normalizedEventId));
    batch.delete(_db.collection('interviews').doc(normalizedEventId));

    // Note: In a real production app, we might also want to delete registrations,
    // but that could be many documents. Consider a Cloud Function or batch deletion.

    await batch.commit();
  }

  Future<Event?> getEventById(String eventId) async {
    final doc = await _db.collection('events').doc(eventId).get();
    if (!doc.exists) return null;
    return Event.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
  }

  // --- Interview Methods ---

  Future<void> upsertInterview(Interview interview) async {
    await _db
        .collection('interviews')
        .doc(interview.id)
        .set(interview.toFirestore(), SetOptions(merge: true));
  }

  Future<Interview?> getInterview(String eventId) async {
    final doc = await _db.collection('interviews').doc(eventId).get();
    if (doc.exists) {
      return Interview.fromFirestore(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    }
    return null;
  }

  Stream<Interview?> streamInterview(String eventId) {
    return _db.collection('interviews').doc(eventId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return Interview.fromFirestore(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    });
  }

  // --- Registration Methods ---

  Future<void> registerForInterview({
    required String interviewId,
    required String candidateId,
    required Map<String, dynamic> formData,
    String? candidateName,
    String? candidateEmail,
  }) async {
    final registrationId = '${interviewId}_$candidateId';
    final registration = Registration(
      id: registrationId,
      interviewId: interviewId,
      candidateId: candidateId,
      formData: formData,
      createdAt: DateTime.now(),
      candidateName: candidateName,
      candidateEmail: candidateEmail,
    );

    await _db
        .collection('registrations')
        .doc(registrationId)
        .set(registration.toFirestore());
  }

  Future<void> updateRegistrationStatus({
    required String registrationId,
    required RegistrationStatus status,
    String? panelId,
  }) async {
    final data = <String, dynamic>{'status': status.name};
    if (status == RegistrationStatus.called) {
      data['calledAt'] = FieldValue.serverTimestamp();
    }
    if (panelId != null) {
      data['panelId'] = panelId;
    }

    await _db.collection('registrations').doc(registrationId).update(data);
  }

  Stream<List<Registration>> streamRegistrations(String interviewId) {
    return _db
        .collection('registrations')
        .where('interviewId', isEqualTo: interviewId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Registration.fromFirestore(doc.data(), doc.id))
              .toList();
        });
  }

  Stream<Registration?> streamUserRegistration(
    String interviewId,
    String userId,
    String? userEmail,
  ) {
    return _db
        .collection('registrations')
        .where('interviewId', isEqualTo: interviewId)
        .snapshots()
        .map((snapshot) {
          for (final doc in snapshot.docs) {
            final reg = Registration.fromFirestore(doc.data(), doc.id);
            if (reg.candidateId == userId ||
                (userEmail != null && reg.candidateEmail == userEmail)) {
              return reg;
            }
          }
          return null;
        });
  }

  Stream<List<Registration>> streamPanelRegistrations(
    String interviewId,
    String panelId,
  ) {
    return _db
        .collection('registrations')
        .where('interviewId', isEqualTo: interviewId)
        .where('panelId', isEqualTo: panelId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => Registration.fromFirestore(doc.data(), doc.id))
              .toList();
          list.sort((a, b) => (a.slotNumber ?? 0).compareTo(b.slotNumber ?? 0));
          return list;
        });
  }

  Future<void> updateRegistrationSlot({
    required String registrationId,
    required String panelId,
    required int slotNumber,
    required DateTime scheduledTime,
  }) async {
    await _db.collection('registrations').doc(registrationId).update({
      'panelId': panelId,
      'slotNumber': slotNumber,
      'scheduledTime': Timestamp.fromDate(scheduledTime),
      'status': RegistrationStatus.scheduled.name,
    });
  }

  Future<void> importCandidatesFromCsv({
    required String interviewId,
    required List<Map<String, dynamic>> parsedCandidates,
  }) async {
    final futures = <Future<void>>[];

    for (var candidate in parsedCandidates) {
      final email = candidate['email']?.toString().trim();
      final name = candidate['name']?.toString().trim();
      final rollNumber = candidate['rollNumber']?.toString().trim();
      final formData = candidate['formData'] as Map<String, dynamic>? ?? {};

      if (email == null || email.isEmpty) continue;

      final userSnapshot = await _db
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      String candidateId;
      if (userSnapshot.docs.isNotEmpty) {
        candidateId = userSnapshot.docs.first.id;
      } else {
        candidateId = 'temp_${email.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')}';
      }

      final registrationId = '${interviewId}_$candidateId';

      final registration = Registration(
        id: registrationId,
        interviewId: interviewId,
        candidateId: candidateId,
        formData: formData,
        createdAt: DateTime.now(),
        candidateName: name,
        candidateEmail: email,
        rollNumber: rollNumber,
      );

      futures.add(
        _db
            .collection('registrations')
            .doc(registrationId)
            .set(registration.toFirestore(), SetOptions(merge: true)),
      );
    }

    await Future.wait(futures);
  }

  /// Distributes candidates across panels using round-robin.
  /// If [randomize] is true, shuffles the order first.
  Future<void> assignCandidatesToPanels({
    required String interviewId,
    required List<String> panelIds,
    required bool randomize,
  }) async {
    if (panelIds.isEmpty) return;

    final snapshot = await _db
        .collection('registrations')
        .where('interviewId', isEqualTo: interviewId)
        .get();

    final registrations = snapshot.docs.toList();
    if (randomize) {
      registrations.shuffle();
    }

    final futures = <Future<void>>[];
    for (var i = 0; i < registrations.length; i++) {
      final panelId = panelIds[i % panelIds.length];
      futures.add(
        registrations[i].reference.update({
          'panelId': panelId,
          'slotNumber': (i ~/ panelIds.length) + 1,
          'status': RegistrationStatus.scheduled.name,
        }),
      );
    }
    await Future.wait(futures);
  }

  /// Computes scheduledTime for each candidate based on interview config.
  Future<void> generateSchedule({
    required String interviewId,
    required Interview interview,
  }) async {
    final startTime = interview.interviewStartTime;
    if (startTime == null) return;

    for (final panel in interview.panels) {
      final snapshot = await _db
          .collection('registrations')
          .where('interviewId', isEqualTo: interviewId)
          .where('panelId', isEqualTo: panel.id)
          .get();

      final docs = snapshot.docs.toList()
        ..sort((a, b) {
          final slotA = (a.data()['slotNumber'] ?? 0) as int;
          final slotB = (b.data()['slotNumber'] ?? 0) as int;
          return slotA.compareTo(slotB);
        });

      final futures = <Future<void>>[];
      for (var i = 0; i < docs.length; i++) {
        int dayOffset = 0;
        int candidateIndex = i;

        if (interview.maxCandidatesPerDay != null &&
            interview.maxCandidatesPerDay! > 0) {
          dayOffset = i ~/ interview.maxCandidatesPerDay!;
          candidateIndex = i % interview.maxCandidatesPerDay!;
        }

        // Calculate how many breaks have occurred before this slot
        final breaksBeforeThis = interview.breakAfterEveryNSlots > 0
            ? candidateIndex ~/ interview.breakAfterEveryNSlots
            : 0;
        final totalMinutes =
            (candidateIndex * interview.slotDurationMinutes) +
            (breaksBeforeThis * interview.breakDurationMinutes);
        final scheduledTime = startTime
            .add(Duration(days: dayOffset))
            .add(Duration(minutes: totalMinutes));

        futures.add(
          docs[i].reference.update({
            'scheduledTime': Timestamp.fromDate(scheduledTime),
            'status': RegistrationStatus.scheduled.name,
          }),
        );
      }
      await Future.wait(futures);
    }
  }

  /// Sets a candidate as the one currently being interviewed.
  Future<void> callCandidate({
    required String interviewId,
    required String registrationId,
    required String candidateId,
    required String candidateName,
    required String panelId,
  }) async {
    final batch = _db.batch();

    // Update the interview doc with the current candidate for this panel
    batch.update(_db.collection('interviews').doc(interviewId), {
      'activeCandidates.$panelId': candidateId,
      'activeCandidateNames.$panelId': candidateName,
    });

    // Update the registration status
    batch.update(_db.collection('registrations').doc(registrationId), {
      'status': RegistrationStatus.called.name,
      'calledAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Marks the current candidate as done and clears live state.
  Future<void> markCandidateDone({
    required String interviewId,
    required String registrationId,
    required String panelId,
  }) async {
    final batch = _db.batch();

    batch.update(_db.collection('interviews').doc(interviewId), {
      'activeCandidates.$panelId': FieldValue.delete(),
      'activeCandidateNames.$panelId': FieldValue.delete(),
    });

    batch.update(_db.collection('registrations').doc(registrationId), {
      'status': RegistrationStatus.done.name,
    });

    await batch.commit();
  }

  /// Marks the current candidate as absent and clears live state.
  Future<void> markCandidateAbsent({
    required String interviewId,
    required String registrationId,
    required String panelId,
  }) async {
    final batch = _db.batch();

    batch.update(_db.collection('interviews').doc(interviewId), {
      'activeCandidates.$panelId': FieldValue.delete(),
      'activeCandidateNames.$panelId': FieldValue.delete(),
    });

    batch.update(_db.collection('registrations').doc(registrationId), {
      'status': RegistrationStatus.absent.name,
    });

    await batch.commit();
  }

  /// Updates the interview lifecycle status.
  Future<void> updateInterviewStatus({
    required String interviewId,
    required String status,
  }) async {
    final batch = _db.batch();
    batch.update(_db.collection('interviews').doc(interviewId), {
      'status': status,
    });
    
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'unknown';
    batch.update(_db.collection('events').doc(interviewId), {
      'status': status,
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  /// Updates the live update message for the interview.
  Future<void> updateLiveMessage(String interviewId, String? message) async {
    await _db.collection('interviews').doc(interviewId).update({
      'liveMessage': message,
    });
  }

  /// Marks a specific panel as completed.
  Future<void> completePanel({
    required String interviewId,
    required String panelId,
  }) async {
    await _db.collection('interviews').doc(interviewId).update({
      'panelStatuses.$panelId': 'completed',
    });
  }

  // --- Announcement Methods (Existing) ---

  Future<String> createAnnouncement({
    required String actorUid,
    required CreateAnnouncementRequest request,
  }) async {
    final normalizedActorUid = _requireTrimmedValue(
      actorUid,
      fieldName: 'actorUid',
    );
    final clubId = _requireTrimmedValue(request.clubId, fieldName: 'clubId');
    final clubName = _requireTrimmedValue(
      request.clubName,
      fieldName: 'clubName',
    );
    final message = _requireTrimmedValue(request.message, fieldName: 'message');
    final topic = request.topic.trim();
    final link = request.link.trim();
    final scanner = request.scanner.trim();
    final visibility = _normalizeAnnouncementVisibility(request.visibility);
    final tag = _requireTrimmedValue(request.tag, fieldName: 'tag');

    _validateMaxLength(
      message,
      fieldName: 'message',
      maxLength: _maxMessageLength,
    );

    final docRef = await _db
        .collection('announcements')
        .add(
          _buildAnnouncementWriteData(
            actorUid: normalizedActorUid,
            clubId: clubId,
            clubName: clubName,
            topic: topic,
            message: message,
            link: link,
            scanner: scanner,
            visibility: visibility,
            tag: tag,
            tagColorValue: request.tagColorValue,
            visibleUntil: request.visibleUntil,
          ),
        );

    return docRef.id;
  }

  Future<void> updateAnnouncement({
    required String actorUid,
    required String announcementId,
    required CreateAnnouncementRequest request,
  }) async {
    final normalizedActorUid = _requireTrimmedValue(
      actorUid,
      fieldName: 'actorUid',
    );
    final normalizedAnnouncementId = _requireTrimmedValue(
      announcementId,
      fieldName: 'announcementId',
    );
    final clubId = _requireTrimmedValue(request.clubId, fieldName: 'clubId');
    final clubName = _requireTrimmedValue(
      request.clubName,
      fieldName: 'clubName',
    );
    final message = _requireTrimmedValue(request.message, fieldName: 'message');
    final topic = request.topic.trim();
    final link = request.link.trim();
    final scanner = request.scanner.trim();
    final visibility = _normalizeAnnouncementVisibility(request.visibility);
    final tag = _requireTrimmedValue(request.tag, fieldName: 'tag');

    _validateMaxLength(
      message,
      fieldName: 'message',
      maxLength: _maxMessageLength,
    );

    await _db
        .collection('announcements')
        .doc(normalizedAnnouncementId)
        .update(
          _buildAnnouncementUpdateData(
            actorUid: normalizedActorUid,
            clubId: clubId,
            clubName: clubName,
            topic: topic,
            message: message,
            link: link,
            scanner: scanner,
            visibility: visibility,
            tag: tag,
            tagColorValue: request.tagColorValue,
            visibleUntil: request.visibleUntil,
          ),
        );
  }

  Future<void> deleteAnnouncement({required String announcementId}) async {
    final normalizedAnnouncementId = _requireTrimmedValue(
      announcementId,
      fieldName: 'announcementId',
    );
    await _db
        .collection('announcements')
        .doc(normalizedAnnouncementId)
        .delete();
  }

  Future<String> createClub({
    required String actorUid,
    required CreateClubRequest request,
  }) async {
    final normalizedActorUid = _requireTrimmedValue(
      actorUid,
      fieldName: 'actorUid',
    );
    final name = _requireTrimmedValue(request.name, fieldName: 'name');
    final category = _requireTrimmedValue(
      request.category,
      fieldName: 'category',
    );
    final description = request.description.trim();
    final tagline = request.tagline.trim();
    final founded = request.founded.trim();
    final faculty = request.faculty.trim();
    final location = request.location.trim();

    _validateMaxLength(name, fieldName: 'name', maxLength: _maxTitleLength);
    _validateMaxLength(
      description,
      fieldName: 'description',
      maxLength: _maxDescriptionLength,
    );
    _validateMaxLength(
      tagline,
      fieldName: 'tagline',
      maxLength: _maxTaglineLength,
    );
    _validateMaxLength(
      location,
      fieldName: 'location',
      maxLength: _maxVenueLength,
    );

    final docRef = await _db
        .collection('clubs')
        .add(
          _buildClubWriteData(
            actorUid: normalizedActorUid,
            name: name,
            category: category,
            description: description,
            tagline: tagline,
            founded: founded,
            faculty: faculty,
            location: location,
          ),
        );
    return docRef.id;
  }

  Future<void> updateClub({
    required String actorUid,
    required String clubId,
    required CreateClubRequest request,
  }) async {
    final normalizedActorUid = _requireTrimmedValue(
      actorUid,
      fieldName: 'actorUid',
    );
    final normalizedClubId = _requireTrimmedValue(clubId, fieldName: 'clubId');
    final name = _requireTrimmedValue(request.name, fieldName: 'name');
    final category = _requireTrimmedValue(
      request.category,
      fieldName: 'category',
    );
    final description = request.description.trim();
    final tagline = request.tagline.trim();
    final founded = request.founded.trim();
    final faculty = request.faculty.trim();
    final location = request.location.trim();

    _validateMaxLength(name, fieldName: 'name', maxLength: _maxTitleLength);
    _validateMaxLength(
      description,
      fieldName: 'description',
      maxLength: _maxDescriptionLength,
    );
    _validateMaxLength(
      tagline,
      fieldName: 'tagline',
      maxLength: _maxTaglineLength,
    );
    _validateMaxLength(
      location,
      fieldName: 'location',
      maxLength: _maxVenueLength,
    );

    await _db
        .collection('clubs')
        .doc(normalizedClubId)
        .update(
          _buildClubUpdateData(
            actorUid: normalizedActorUid,
            name: name,
            category: category,
            description: description,
            tagline: tagline,
            founded: founded,
            faculty: faculty,
            location: location,
          ),
        );
  }

  Future<void> deleteClub({required String clubId}) async {
    final normalizedClubId = _requireTrimmedValue(clubId, fieldName: 'clubId');
    final clubRef = _db.collection('clubs').doc(normalizedClubId);
    final clubSnapshot = await clubRef.get();
    if (!clubSnapshot.exists) {
      throw StateError('Club does not exist.');
    }

    final membersSnapshot = await clubRef.collection('members').get();
    final membershipsSnapshot = await _db
        .collection('memberships')
        .where('clubId', isEqualTo: normalizedClubId)
        .get();
    final eventsSnapshot = await _db
        .collection('events')
        .where('clubId', isEqualTo: normalizedClubId)
        .get();
    final announcementsSnapshot = await _db
        .collection('announcements')
        .where('clubId', isEqualTo: normalizedClubId)
        .get();

    final refsToDelete = <DocumentReference<Map<String, dynamic>>>[
      ...membersSnapshot.docs.map((doc) => doc.reference),
      ...membershipsSnapshot.docs.map((doc) => doc.reference),
      ...eventsSnapshot.docs.map((doc) => doc.reference),
      ...announcementsSnapshot.docs.map((doc) => doc.reference),
      clubRef,
    ];

    await _deleteRefsInBatches(refsToDelete);
  }

  Future<void> updateMemberRole({
    required String clubId,
    required String memberUserId,
    required String newRole,
  }) async {
    final normalizedClubId = _requireTrimmedValue(clubId, fieldName: 'clubId');
    final normalizedMemberUserId = _requireTrimmedValue(
      memberUserId,
      fieldName: 'memberUserId',
    );
    final normalizedRole = _normalizeRole(newRole);
    final membershipRef = _db
        .collection('memberships')
        .doc('${normalizedClubId}_$normalizedMemberUserId');
    final memberRef = _db
        .collection('clubs')
        .doc(normalizedClubId)
        .collection('members')
        .doc(normalizedMemberUserId);

    final members = await getClubMembers(normalizedClubId);
    final executiveCount = members
        .where((member) => member.role.toLowerCase() == 'executive')
        .length;

    final membershipSnapshot = await membershipRef.get();
    if (!membershipSnapshot.exists) {
      throw StateError('Membership does not exist.');
    }

    final memberSnapshot = await memberRef.get();
    if (!memberSnapshot.exists) {
      throw StateError('Club member does not exist.');
    }

    final currentRole =
        membershipSnapshot.data()?['role']?.toString().trim() ?? 'Member';
    final normalizedCurrentRole = _normalizeRole(currentRole);
    if (normalizedCurrentRole == normalizedRole) {
      return;
    }

    if (normalizedCurrentRole == 'Executive' &&
        normalizedRole == 'Member' &&
        executiveCount <= 1) {
      throw StateError('A club must have at least one executive.');
    }

    final batch = _db.batch();
    batch.update(membershipRef, {'role': normalizedRole});
    batch.update(memberRef, {'role': normalizedRole});
    await batch.commit();
  }

  Future<void> joinClub({
    required String actorUid,
    required JoinClubRequest request,
  }) async {
    final normalizedActorUid = _requireTrimmedValue(
      actorUid,
      fieldName: 'actorUid',
    );
    final clubId = _requireTrimmedValue(request.clubId, fieldName: 'clubId');
    final role = _normalizeRole(request.role);
    final membershipId = '${clubId}_$normalizedActorUid';
    final clubRef = _db.collection('clubs').doc(clubId);
    final memberRef = clubRef.collection('members').doc(normalizedActorUid);
    final membershipRef = _db.collection('memberships').doc(membershipId);
    final userRef = _db.collection('users').doc(normalizedActorUid);

    final clubSnapshot = await clubRef.get();
    if (!clubSnapshot.exists) {
      throw StateError('Club does not exist.');
    }

    final membershipSnapshot = await membershipRef.get();
    if (membershipSnapshot.exists) {
      throw StateError('User is already a member of this club.');
    }

    final memberSnapshot = await memberRef.get();
    if (memberSnapshot.exists) {
      throw StateError('User already exists in the club members list.');
    }

    final userSnapshot = await userRef.get();
    if (!userSnapshot.exists) {
      throw StateError('User profile does not exist.');
    }

    final userData = userSnapshot.data() as Map<String, dynamic>;
    final memberName = _requireTrimmedValue(
      userData['name']?.toString() ?? '',
      fieldName: 'memberName',
    );
    final memberBranch = (userData['branch']?.toString() ?? '').trim();

    final batch = _db.batch();
    batch.set(
      membershipRef,
      JoinClubRequest(
        clubId: clubId,
        role: role,
      ).toMembershipFirestore(actorUid: normalizedActorUid),
    );
    batch.set(memberRef, {
      'name': memberName,
      'role': role,
      'avatar': _avatarFromName(memberName),
      'branch': memberBranch,
    });
    batch.update(clubRef, {'memberCount': FieldValue.increment(1)});
    await batch.commit();
  }

  Future<void> leaveClub({
    required String actorUid,
    required String clubId,
  }) async {
    final normalizedActorUid = _requireTrimmedValue(
      actorUid,
      fieldName: 'actorUid',
    );
    final normalizedClubId = _requireTrimmedValue(clubId, fieldName: 'clubId');
    final membershipId = '${normalizedClubId}_$normalizedActorUid';
    final clubRef = _db.collection('clubs').doc(normalizedClubId);
    final memberRef = clubRef.collection('members').doc(normalizedActorUid);
    final membershipRef = _db.collection('memberships').doc(membershipId);

    final clubSnapshot = await clubRef.get();
    if (!clubSnapshot.exists) {
      throw StateError('Club does not exist.');
    }

    final membershipSnapshot = await membershipRef.get();
    if (!membershipSnapshot.exists) {
      throw StateError('User is not a member of this club.');
    }

    final memberSnapshot = await memberRef.get();
    if (!memberSnapshot.exists) {
      throw StateError('User is not listed in the club members list.');
    }

    final batch = _db.batch();
    batch.delete(membershipRef);
    batch.delete(memberRef);
    batch.update(clubRef, {'memberCount': FieldValue.increment(-1)});
    await batch.commit();
  }

  Future<void> removeMemberFromClub({
    required String clubId,
    required String memberUserId,
  }) async {
    final normalizedClubId = _requireTrimmedValue(clubId, fieldName: 'clubId');
    final normalizedMemberUserId = _requireTrimmedValue(
      memberUserId,
      fieldName: 'memberUserId',
    );
    final membershipId = '${normalizedClubId}_$normalizedMemberUserId';
    final clubRef = _db.collection('clubs').doc(normalizedClubId);
    final memberRef = clubRef.collection('members').doc(normalizedMemberUserId);
    final membershipRef = _db.collection('memberships').doc(membershipId);

    final clubSnapshot = await clubRef.get();
    if (!clubSnapshot.exists) {
      throw StateError('Club does not exist.');
    }

    final membershipSnapshot = await membershipRef.get();
    if (!membershipSnapshot.exists) {
      throw StateError('User is not a member of this club.');
    }

    final memberSnapshot = await memberRef.get();
    if (!memberSnapshot.exists) {
      throw StateError('User is not listed in the club members list.');
    }

    final batch = _db.batch();
    batch.delete(membershipRef);
    batch.delete(memberRef);
    batch.update(clubRef, {'memberCount': FieldValue.increment(-1)});
    await batch.commit();
  }

  Future<void> submitJoinRequest({
    required String actorUid,
    required String clubId,
  }) async {
    final normalizedActorUid = _requireTrimmedValue(
      actorUid,
      fieldName: 'actorUid',
    );
    final normalizedClubId = _requireTrimmedValue(clubId, fieldName: 'clubId');

    final clubRef = _db.collection('clubs').doc(normalizedClubId);
    final clubSnapshot = await clubRef.get();
    if (!clubSnapshot.exists) {
      throw StateError('Club does not exist.');
    }

    final membershipId = '${normalizedClubId}_$normalizedActorUid';
    final membershipRef = _db.collection('memberships').doc(membershipId);
    final membershipSnapshot = await membershipRef.get();
    if (membershipSnapshot.exists) {
      throw StateError('You are already a member of this club.');
    }

    final requestId = '${normalizedClubId}_$normalizedActorUid';
    final requestRef = _db.collection('join_requests').doc(requestId);
    final requestSnapshot = await requestRef.get();
    if (requestSnapshot.exists) {
      final existingStatus =
          requestSnapshot.data()?['status']?.toString() ?? '';
      if (existingStatus == 'pending') {
        throw StateError('You already have a pending request for this club.');
      }
      // Delete stale rejected/approved request so the new set() is treated
      // as a 'create' by Firestore security rules.
      await requestRef.delete();
    }

    final userRef = _db.collection('users').doc(normalizedActorUid);
    final userSnapshot = await userRef.get();
    if (!userSnapshot.exists) {
      throw StateError('User profile does not exist.');
    }

    final userData = userSnapshot.data() as Map<String, dynamic>;
    final userName = (userData['name']?.toString() ?? '').trim();
    final userBranch = (userData['branch']?.toString() ?? '').trim();

    await requestRef.set({
      'userId': normalizedActorUid,
      'clubId': normalizedClubId,
      'userName': userName,
      'userBranch': userBranch,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> cancelJoinRequest({
    required String actorUid,
    required String clubId,
  }) async {
    final normalizedActorUid = _requireTrimmedValue(
      actorUid,
      fieldName: 'actorUid',
    );
    final normalizedClubId = _requireTrimmedValue(clubId, fieldName: 'clubId');

    final requestId = '${normalizedClubId}_$normalizedActorUid';
    final requestRef = _db.collection('join_requests').doc(requestId);
    final requestSnapshot = await requestRef.get();
    if (!requestSnapshot.exists) {
      throw StateError('No join request found.');
    }

    final status = requestSnapshot.data()?['status']?.toString() ?? '';
    if (status != 'pending') {
      throw StateError('This request has already been $status.');
    }

    await requestRef.delete();
  }

  Future<void> approveJoinRequest({
    required String actorUid,
    required String requestId,
  }) async {
    final normalizedActorUid = _requireTrimmedValue(
      actorUid,
      fieldName: 'actorUid',
    );
    final normalizedRequestId = _requireTrimmedValue(
      requestId,
      fieldName: 'requestId',
    );

    final requestRef = _db.collection('join_requests').doc(normalizedRequestId);
    final requestSnapshot = await requestRef.get();
    if (!requestSnapshot.exists) {
      throw StateError('Join request does not exist.');
    }

    final requestData = requestSnapshot.data() as Map<String, dynamic>;
    final status = requestData['status']?.toString() ?? '';
    if (status != 'pending') {
      throw StateError('This request has already been $status.');
    }

    final applicantUid = requestData['userId']?.toString() ?? '';
    final clubId = requestData['clubId']?.toString() ?? '';
    final userName = requestData['userName']?.toString() ?? '';
    final userBranch = requestData['userBranch']?.toString() ?? '';

    if (applicantUid.isEmpty || clubId.isEmpty) {
      throw StateError('Invalid join request data.');
    }

    final clubRef = _db.collection('clubs').doc(clubId);
    final clubSnapshot = await clubRef.get();
    if (!clubSnapshot.exists) {
      throw StateError('Club does not exist.');
    }

    final membershipId = '${clubId}_$applicantUid';
    final membershipRef = _db.collection('memberships').doc(membershipId);
    final memberRef = clubRef.collection('members').doc(applicantUid);

    final memberName = userName.isNotEmpty ? userName : 'Member';

    final batch = _db.batch();
    batch.set(membershipRef, {
      'userId': applicantUid,
      'clubId': clubId,
      'role': 'Member',
      'joinedAt': FieldValue.serverTimestamp(),
    });
    batch.set(memberRef, {
      'name': memberName,
      'role': 'Member',
      'avatar': _avatarFromName(memberName),
      'branch': userBranch,
    });
    batch.update(clubRef, {'memberCount': FieldValue.increment(1)});
    batch.update(requestRef, {
      'status': 'approved',
      'resolvedBy': normalizedActorUid,
      'resolvedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> rejectJoinRequest({
    required String actorUid,
    required String requestId,
  }) async {
    final normalizedActorUid = _requireTrimmedValue(
      actorUid,
      fieldName: 'actorUid',
    );
    final normalizedRequestId = _requireTrimmedValue(
      requestId,
      fieldName: 'requestId',
    );

    final requestRef = _db.collection('join_requests').doc(normalizedRequestId);
    final requestSnapshot = await requestRef.get();
    if (!requestSnapshot.exists) {
      throw StateError('Join request does not exist.');
    }

    final status = requestSnapshot.data()?['status']?.toString() ?? '';
    if (status != 'pending') {
      throw StateError('This request has already been $status.');
    }

    await requestRef.update({
      'status': 'rejected',
      'resolvedBy': normalizedActorUid,
      'resolvedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<JoinRequestModel>> getPendingJoinRequests(String clubId) async {
    final normalizedClubId = _requireTrimmedValue(clubId, fieldName: 'clubId');

    final snapshot = await _db
        .collection('join_requests')
        .where('clubId', isEqualTo: normalizedClubId)
        .where('status', isEqualTo: 'pending')
        .get();

    final requests = snapshot.docs
        .map((doc) => JoinRequestModel.fromFirestore(doc.data(), doc.id))
        .toList();
    requests.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return requests;
  }

  Future<JoinRequestModel?> getUserPendingRequest({
    required String userId,
    required String clubId,
  }) async {
    final normalizedUserId = _requireTrimmedValue(userId, fieldName: 'userId');
    final normalizedClubId = _requireTrimmedValue(clubId, fieldName: 'clubId');

    final requestId = '${normalizedClubId}_$normalizedUserId';
    final requestRef = _db.collection('join_requests').doc(requestId);
    final requestSnapshot = await requestRef.get();

    if (!requestSnapshot.exists) {
      return null;
    }

    final data = requestSnapshot.data() as Map<String, dynamic>;
    if (data['status']?.toString() != 'pending') {
      return null;
    }

    return JoinRequestModel.fromFirestore(data, requestSnapshot.id);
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
    final upcoming = events
        .where(
          (event) =>
              !event.isPast ||
              (event.type == EventType.interview &&
                  event.status == EventStatus.live),
        )
        .toList()
      ..sort((a, b) {
        final aIsLiveInterview =
            a.type == EventType.interview && a.status == EventStatus.live;
        final bIsLiveInterview =
            b.type == EventType.interview && b.status == EventStatus.live;
        if (aIsLiveInterview && !bIsLiveInterview) return -1;
        if (!aIsLiveInterview && bIsLiveInterview) return 1;
        return a.date.compareTo(b.date);
      });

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

  Future<List<Announcement>> getAnnouncements({
    required String viewerUid,
    int? limit,
  }) async {
    final normalizedViewerUid = viewerUid.trim();
    final isGuest = normalizedViewerUid.isEmpty;

    final snapshot = await _db.collection('announcements').get();
    final allAnnouncements = snapshot.docs
        .map((doc) => Announcement.fromFirestore(doc.data(), doc.id))
        .toList();

    Set<String> memberClubIds = {};
    if (!isGuest) {
      final membershipsSnapshot = await _db
          .collection('memberships')
          .where('userId', isEqualTo: normalizedViewerUid)
          .get();
      memberClubIds = membershipsSnapshot.docs
          .map((doc) => doc.data()['clubId']?.toString() ?? '')
          .where((clubId) => clubId.isNotEmpty)
          .toSet();
    }

    final announcements = allAnnouncements.where((announcement) {
      if (announcement.isExpiredInFeed) {
        return false;
      }
      if (!announcement.isClubMembersOnly) {
        return true;
      }
      return memberClubIds.contains(announcement.clubId);
    }).toList();
    announcements.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final cap = limit ?? 0;
    if (cap > 0 && announcements.length > cap) {
      return announcements.take(cap).toList();
    }

    return announcements;
  }

  Future<HomeData> getHomeData(String uid) async {
    if (uid.trim().isEmpty) {
      final results = await Future.wait<dynamic>([
        getUpcomingEvents(limit: 10),
        getAnnouncements(viewerUid: uid, limit: 10),
      ]);

      return HomeData(
        joinedClubs: const [],
        upcomingEvents: results[0] as List<Event>,
        announcements: results[1] as List<Announcement>,
      );
    }

    final results = await Future.wait<dynamic>([
      getUserClubs(uid),
      getUpcomingEvents(limit: 10),
      getAnnouncements(viewerUid: uid, limit: 10),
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
      getClubAnnouncements(baseClub.id),
    ]);

    return ClubDetailData(
      club: (results[0] as Club?) ?? baseClub,
      members: results[1] as List<ClubMember>,
      upcomingEvents: results[2] as List<Event>,
      pastEvents: results[3] as List<Event>,
      notices: results[4] as List<Announcement>,
    );
  }

  Future<List<Announcement>> getClubAnnouncements(
    String clubId, {
    int? limit,
  }) async {
    final normalizedClubId = _requireTrimmedValue(clubId, fieldName: 'clubId');
    final snapshot = await _db
        .collection('announcements')
        .where('clubId', isEqualTo: normalizedClubId)
        .get();

    final announcements =
        snapshot.docs
            .map((doc) => Announcement.fromFirestore(doc.data(), doc.id))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final cap = limit ?? 0;
    if (cap > 0 && announcements.length > cap) {
      return announcements.take(cap).toList();
    }
    return announcements;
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
    final normalizedEvents = await _normalizeEventTagsByClubCategory(events);
    normalizedEvents.sort((a, b) => a.date.compareTo(b.date));
    return normalizedEvents;
  }

  List<List<String>> _chunk(List<String> values, int size) {
    final chunks = <List<String>>[];
    for (var index = 0; index < values.length; index += size) {
      final end = (index + size < values.length) ? index + size : values.length;
      chunks.add(values.sublist(index, end));
    }
    return chunks;
  }

  Future<void> _deleteRefsInBatches(
    List<DocumentReference<Map<String, dynamic>>> refs,
  ) async {
    const batchSize = 400;
    for (var index = 0; index < refs.length; index += batchSize) {
      final end = (index + batchSize < refs.length)
          ? index + batchSize
          : refs.length;
      final batch = _db.batch();
      for (final ref in refs.sublist(index, end)) {
        batch.delete(ref);
      }
      await batch.commit();
    }
  }

  String _requireTrimmedValue(String value, {required String fieldName}) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        value,
        fieldName,
        '$fieldName cannot be empty.',
      );
    }
    return normalized;
  }

  void _validateMaxLength(
    String value, {
    required String fieldName,
    required int maxLength,
  }) {
    if (value.length > maxLength) {
      throw ArgumentError.value(
        value,
        fieldName,
        '$fieldName must be at most $maxLength characters.',
      );
    }
  }

  void _validateDate(DateTime value, {required String fieldName}) {
    if (value.millisecondsSinceEpoch <= 0) {
      throw ArgumentError.value(value, fieldName, '$fieldName is invalid.');
    }
  }

  String _normalizeAnnouncementVisibility(String rawVisibility) {
    final normalized = _requireTrimmedValue(
      rawVisibility,
      fieldName: 'visibility',
    ).toLowerCase();
    if (!_allowedAnnouncementVisibility.contains(normalized)) {
      throw ArgumentError.value(
        rawVisibility,
        'visibility',
        'visibility must be one of ${_allowedAnnouncementVisibility.join(', ')}.',
      );
    }
    return normalized;
  }

  String _normalizeRole(String rawRole) {
    final normalized = _requireTrimmedValue(rawRole, fieldName: 'role');
    final lower = normalized.toLowerCase();
    if (lower == 'member') {
      return 'Member';
    }
    if (lower == 'executive') {
      return 'Executive';
    }
    if (!_allowedMembershipRoles.contains(normalized)) {
      throw ArgumentError.value(
        rawRole,
        'role',
        'role must be one of ${_allowedMembershipRoles.join(', ')}.',
      );
    }
    return normalized;
  }

  String _avatarFromName(String name) {
    final normalized = name.trim();
    if (normalized.isEmpty) {
      return '?';
    }
    return normalized[0].toUpperCase();
  }

  Map<String, dynamic> _buildEventWriteData({
    required String actorUid,
    required String title,
    required String clubId,
    required String clubName,
    required DateTime date,
    required String venue,
    required String description,
    required String tag,
    required int accentColorValue,
    required EventType type,
    required EventStatus status,
    String? bannerUrl,
  }) {
    return CreateEventRequest(
      title: title,
      clubId: clubId,
      clubName: clubName,
      date: date,
      venue: venue,
      description: description,
      tag: tag,
      accentColorValue: accentColorValue,
      type: type,
      status: status,
      bannerUrl: bannerUrl,
    ).toFirestore(actorUid);
  }

  Map<String, dynamic> _buildEventUpdateData({
    required String actorUid,
    required String title,
    required String clubId,
    required String clubName,
    required DateTime date,
    required String venue,
    required String description,
    required String tag,
    required int accentColorValue,
    required EventType type,
    required EventStatus status,
    String? bannerUrl,
  }) {
    return {
      'title': title,
      'clubId': clubId,
      'clubName': clubName,
      'date': Timestamp.fromDate(date),
      'venue': venue,
      'description': description,
      'tag': tag,
      'accentColor': accentColorValue,
      'type': type.name,
      'status': status.name,
      if (bannerUrl != null) 'bannerUrl': bannerUrl,
      'updatedBy': actorUid,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> _buildAnnouncementWriteData({
    required String actorUid,
    required String clubId,
    required String clubName,
    required String topic,
    required String message,
    required String link,
    required String scanner,
    required String visibility,
    required String tag,
    required int tagColorValue,
    DateTime? visibleUntil,
  }) {
    return CreateAnnouncementRequest(
      clubId: clubId,
      clubName: clubName,
      topic: topic,
      message: message,
      link: link,
      scanner: scanner,
      visibility: visibility,
      tag: tag,
      tagColorValue: tagColorValue,
      visibleUntil: visibleUntil,
    ).toFirestore(actorUid);
  }

  Map<String, dynamic> _buildAnnouncementUpdateData({
    required String actorUid,
    required String clubId,
    required String clubName,
    required String topic,
    required String message,
    required String link,
    required String scanner,
    required String visibility,
    required String tag,
    required int tagColorValue,
    DateTime? visibleUntil,
  }) {
    return {
      'clubId': clubId,
      'clubName': clubName,
      'topic': topic,
      'message': message,
      'link': link,
      'scanner': scanner,
      'visibility': visibility,
      'tag': tag,
      'tagColor': tagColorValue,
      if (visibleUntil != null)
        'visibleUntil': Timestamp.fromDate(visibleUntil)
      else
        'visibleUntil': FieldValue.delete(),
      'updatedBy': actorUid,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> _buildClubWriteData({
    required String actorUid,
    required String name,
    required String category,
    required String description,
    required String tagline,
    required String founded,
    required String faculty,
    required String location,
  }) {
    return CreateClubRequest(
      name: name,
      category: category,
      description: description,
      tagline: tagline,
      founded: founded,
      faculty: faculty,
      location: location,
    ).toFirestore(actorUid);
  }

  Map<String, dynamic> _buildClubUpdateData({
    required String actorUid,
    required String name,
    required String category,
    required String description,
    required String tagline,
    required String founded,
    required String faculty,
    required String location,
  }) {
    return {
      'name': name,
      'category': category,
      'description': description,
      'tagline': tagline,
      'founded': founded,
      'faculty': faculty,
      'location': location,
      'updatedBy': actorUid,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Future<List<Event>> getAllEvents() async {
    return _fetchEvents();
  }

  Stream<List<Event>> streamAllEvents() {
    return _db.collection('events').snapshots().asyncMap((snapshot) async {
      final events = snapshot.docs
          .map((doc) => Event.fromFirestore(doc.data(), doc.id))
          .where((event) => event.title.trim().isNotEmpty)
          .toList();
      final normalizedEvents = await _normalizeEventTagsByClubCategory(events);
      normalizedEvents.sort((a, b) => a.date.compareTo(b.date));
      return normalizedEvents;
    });
  }

  Future<List<Event>> _normalizeEventTagsByClubCategory(
    List<Event> events,
  ) async {
    if (events.isEmpty) {
      return events;
    }

    final clubSnapshot = await _db.collection('clubs').get();
    final categoryByClubId = <String, String>{};
    for (final doc in clubSnapshot.docs) {
      final category = doc.data()['category']?.toString() ?? '';
      categoryByClubId[doc.id] = _normalizeEventTag(category);
    }

    return events.map((event) {
      final categoryTag = categoryByClubId[event.clubId];
      if (categoryTag == null || categoryTag.isEmpty) {
        return event.copyWith(tag: _normalizeEventTag(event.tag));
      }
      return event.copyWith(tag: categoryTag);
    }).toList();
  }

  Future<String> _resolveClubEventTag({
    required String clubId,
    required String fallbackTag,
  }) async {
    final clubSnapshot = await _db.collection('clubs').doc(clubId).get();
    if (!clubSnapshot.exists) {
      return _normalizeEventTag(fallbackTag);
    }
    final category = clubSnapshot.data()?['category']?.toString() ?? '';
    if (category.trim().isEmpty) {
      return _normalizeEventTag(fallbackTag);
    }
    return _normalizeEventTag(category);
  }

  String _normalizeEventTag(String rawTag) {
    final normalized = rawTag.trim().toLowerCase();
    if (normalized == 'technical') {
      return _eventTagTechnical;
    }
    if (normalized == 'cultural') {
      return _eventTagCultural;
    }
    if (normalized == 'student welfare' || normalized == 'welfare') {
      return _eventTagStudentWelfare;
    }
    if (normalized == 'other' || normalized == 'others') {
      return _eventTagOthers;
    }
    if (normalized == _eventTagAll.toLowerCase()) {
      return _eventTagOthers;
    }
    return _eventTagOthers;
  }
}
