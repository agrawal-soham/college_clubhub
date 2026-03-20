import 'package:flutter/foundation.dart';

import '../models/membership_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../services/membership_service.dart';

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
  bool _isLoading = false;
  bool _hasLoaded = false;
  bool _isAppAdmin = false;
  bool _isAppExecutive = false;

  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool get isAppAdmin => _isAppAdmin;
  bool get isAppExecutive => _isAppExecutive;
  Map<String, String> get roleByClubId => Map<String, String>.unmodifiable(_roleByClubId);

  String? roleInClub(String clubId) {
    return _roleByClubId[clubId.trim()];
  }

  bool isMember(String clubId) {
    return roleInClub(clubId) != null;
  }

  bool isExecutive(String clubId) {
    return roleInClub(clubId)?.toLowerCase() == 'executive';
  }

  Future<void> refresh() async {
    if (_isLoading) {
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        _membershipService.fetchMembershipsForUser(userId),
        _firestoreService.getUser(userId),
      ]);

      final memberships = results[0] as List<MembershipModel>;
      final user = results[1] as UserModel?;

      _roleByClubId
        ..clear()
        ..addEntries(
          memberships.map(
            (membership) => MapEntry(membership.clubId.trim(), membership.role),
          ),
        );
      _isAppAdmin = user?.isAdmin == true;
      _isAppExecutive = user?.isExecutive == true;
      _hasLoaded = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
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
}
