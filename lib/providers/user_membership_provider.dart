import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/membership_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../services/membership_service.dart';
import '../services/notification_service.dart';

class UserMembershipProvider extends ChangeNotifier {
  UserMembershipProvider({
    required this.userId,
    required MembershipService membershipService,
    required FirestoreService firestoreService,
  }) : _membershipService = membershipService,
       _firestoreService = firestoreService;

  final String userId;
  final MembershipService _membershipService;
  final FirestoreService _firestoreService;

  final Map<String, String> _roleByClubId = <String, String>{};
  final Set<String> _pendingClubIds = <String>{};
  bool _isLoading = false;
  bool _hasLoaded = false;
  bool _isAppAdmin = false;

  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool get isAppAdmin => _isAppAdmin;
  Map<String, String> get roleByClubId =>
      Map<String, String>.unmodifiable(_roleByClubId);

  String? roleInClub(String clubId) {
    return _roleByClubId[clubId.trim()];
  }

  bool isMember(String clubId) {
    return roleInClub(clubId) != null;
  }

  bool isExecutive(String clubId) {
    return roleInClub(clubId)?.toLowerCase() == 'executive';
  }

  bool hasPendingRequest(String clubId) {
    return _pendingClubIds.contains(clubId.trim());
  }

  Future<void> refresh() async {
    if (_isLoading) {
      return;
    }

    if (userId.trim().isEmpty) {
      _roleByClubId.clear();
      _pendingClubIds.clear();
      _isAppAdmin = false;
      _hasLoaded = true;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        _membershipService.fetchMembershipsForUser(userId),
        _firestoreService.getUser(userId),
        _fetchPendingRequestClubIds().catchError((_) => const <String>{}),
      ]);

      final memberships = results[0] as List<MembershipModel>;
      final user = results[1] as UserModel?;
      final pendingClubIds = results[2] as Set<String>;
      final oldRoles = Map<String, String>.from(_roleByClubId);

      _roleByClubId
        ..clear()
        ..addEntries(
          memberships.map(
            (membership) => MapEntry(membership.clubId.trim(), membership.role),
          ),
        );
      _isAppAdmin = user?.isAdmin == true;
      _hasLoaded = true;

      if (!kIsWeb && defaultTargetPlatform != TargetPlatform.windows) {
        // Run FCM topic synchronization in the background to avoid blocking the UI / membership loading.
        NotificationService.instance
            .syncTopics(oldRoles, _roleByClubId)
            .catchError((_) {});
      }

      _pendingClubIds
        ..clear()
        ..addAll(pendingClubIds);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Set<String>> _fetchPendingRequestClubIds() async {
    final normalizedUserId = userId.trim();
    if (normalizedUserId.isEmpty) {
      return const <String>{};
    }

    final snapshot = await FirebaseFirestore.instance
        .collection('join_requests')
        .where('userId', isEqualTo: normalizedUserId)
        .where('status', isEqualTo: 'pending')
        .get();

    return snapshot.docs
        .map((doc) => (doc.data()['clubId']?.toString() ?? '').trim())
        .where((clubId) => clubId.isNotEmpty)
        .toSet();
  }

  void setOptimisticRole({required String clubId, String? role}) {
    final normalizedClubId = clubId.trim();
    if (normalizedClubId.isEmpty) {
      return;
    }

    if (role == null) {
      _roleByClubId.remove(normalizedClubId);
    } else {
      _roleByClubId[normalizedClubId] = role;
    }
    notifyListeners();
  }

  void setOptimisticPending({required String clubId, required bool pending}) {
    final normalizedClubId = clubId.trim();
    if (normalizedClubId.isEmpty) {
      return;
    }

    if (pending) {
      _pendingClubIds.add(normalizedClubId);
    } else {
      _pendingClubIds.remove(normalizedClubId);
    }
    notifyListeners();
  }
}
