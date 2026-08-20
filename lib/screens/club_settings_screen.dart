import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/club_member_model.dart';
import '../models/club_model.dart';
import '../models/join_request_model.dart';
import '../providers/user_membership_provider.dart';
import '../services/firestore_service.dart';
import '../utils/theme.dart';
import 'announcement_form_screen.dart';
import 'club_form_screen.dart';
import 'event_form_screen.dart';

class ClubSettingsScreen extends StatefulWidget {
  const ClubSettingsScreen({
    super.key,
    required this.clubId,
    required this.initialClub,
  });

  final String clubId;
  final Club initialClub;

  @override
  State<ClubSettingsScreen> createState() => _ClubSettingsScreenState();
}

class _ClubSettingsScreenState extends State<ClubSettingsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  late Future<_ClubSettingsData> _settingsFuture;
  String? _updatingMemberId;
  String? _processingRequestId;
  bool _didScheduleUnauthorizedPop = false;
  bool _hasChanged = false;

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _settingsFuture = _loadSettings();
  }

  Future<_ClubSettingsData> _loadSettings() async {
    final memberships = context.read<UserMembershipProvider>();
    final canViewPendingRequests =
        memberships.isAppAdmin || memberships.isExecutive(widget.clubId);
    final results = await Future.wait<dynamic>([
      _firestoreService.getClubById(widget.clubId),
      _firestoreService.getClubMembers(widget.clubId),
      if (canViewPendingRequests)
        _firestoreService.getPendingJoinRequests(widget.clubId),
    ]);

    return _ClubSettingsData(
      club: (results[0] as Club?) ?? widget.initialClub,
      members: results[1] as List<ClubMember>,
      pendingRequests: canViewPendingRequests
          ? results[2] as List<JoinRequestModel>
          : const <JoinRequestModel>[],
    );
  }

  Future<void> _refresh() async {
    final future = _loadSettings();
    setState(() {
      _settingsFuture = future;
    });
    try {
      await future;
    } catch (_) {}
  }

  Future<void> _openEditClubForm(Club club) async {
    final memberships = context.read<UserMembershipProvider>();
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<UserMembershipProvider>.value(
          value: memberships,
          child: ClubFormScreen(existingClub: club),
        ),
      ),
    );

    if (result == null) {
      return;
    }

    _hasChanged = true;
    await _refresh();

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Club details updated.'),
        backgroundColor: Color(0xFF1F1F1F),
      ),
    );
  }

  Future<void> _openEventForm(Club club) async {
    final memberships = context.read<UserMembershipProvider>();
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<UserMembershipProvider>.value(
          value: memberships,
          child: EventFormScreen(clubId: club.id, clubName: club.name),
        ),
      ),
    );

    if (result == null) {
      return;
    }

    _hasChanged = true;
    if (!mounted) {
      return;
    }

    _showSnackBar('Event created.');
  }

  Future<void> _openAnnouncementForm(Club club) async {
    final memberships = context.read<UserMembershipProvider>();
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<UserMembershipProvider>.value(
          value: memberships,
          child: AnnouncementFormScreen(clubId: club.id, clubName: club.name),
        ),
      ),
    );

    if (result == null) {
      return;
    }

    _hasChanged = true;
    if (!mounted) {
      return;
    }

    _showSnackBar('Notice created.');
  }

  Future<bool> _handlePop() async {
    Navigator.of(context).pop(_hasChanged ? 'changed' : null);
    return false;
  }

  Future<void> _toggleRole({
    required ClubMember member,
    required List<ClubMember> members,
  }) async {
    final memberships = context.read<UserMembershipProvider>();
    if (!memberships.isAppAdmin && !memberships.isExecutive(widget.clubId)) {
      _showSnackBar('Only admins and executives can manage club member roles.', isError: true);
      return;
    }

    final newRole = member.role.toLowerCase() == 'executive'
        ? 'Member'
        : 'Executive';
    final executiveCount = members
        .where((entry) => entry.role.toLowerCase() == 'executive')
        .length;

    if (member.role.toLowerCase() == 'executive' &&
        newRole == 'Member' &&
        executiveCount <= 1) {
      _showSnackBar('A club must have at least one executive.', isError: true);
      return;
    }

    setState(() => _updatingMemberId = member.id);

    try {
      await _firestoreService.updateMemberRole(
        clubId: widget.clubId,
        memberUserId: member.id,
        newRole: newRole,
      );

      if (member.id == _currentUser?.uid) {
        await memberships.refresh();
      }

      _hasChanged = true;
      await _refresh();

      if (!mounted) {
        return;
      }

      _showSnackBar(
        newRole == 'Executive'
            ? '${member.shortName} is now an executive.'
            : '${member.shortName} is now a member.',
      );
    } catch (error) {
      _showSnackBar(
        error is StateError ? error.message : 'Could not update the role.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _updatingMemberId = null);
      }
    }
  }

  Future<void> _removeMember({
    required ClubMember member,
  }) async {
    final memberships = context.read<UserMembershipProvider>();
    if (!memberships.isAppAdmin && !memberships.isExecutive(widget.clubId)) {
      _showSnackBar('Only admins and executives can remove members.', isError: true);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final t = context.appTokens;
        final isLight = context.isLightMode;
        return AlertDialog(
          backgroundColor: isLight ? t.surface : const Color(0xFF1A1A1A),
          title: Text(
            'Remove Member',
            style: TextStyle(color: isLight ? t.primaryText : Colors.white),
          ),
          content: Text(
            'Remove ${member.name} from the club?',
            style: TextStyle(
              color: isLight ? t.secondaryText : Colors.white.withOpacity(0.75),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Remove',
                style: TextStyle(color: Color(0xFF8B1A1A)),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    setState(() => _updatingMemberId = member.id);

    try {
      await _firestoreService.removeMemberFromClub(
        clubId: widget.clubId,
        memberUserId: member.id,
      );

      if (member.id == _currentUser?.uid) {
        await memberships.refresh();
      }

      _hasChanged = true;
      await _refresh();

      if (!mounted) {
        return;
      }

      _showSnackBar('${member.shortName} has been removed from the club.');
    } catch (error) {
      _showSnackBar(
        error is StateError ? error.message : 'Could not remove member.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _updatingMemberId = null);
      }
    }
  }

  Future<void> _approveRequest(JoinRequestModel request) async {
    final user = _currentUser;
    if (user == null) {
      return;
    }

    setState(() => _processingRequestId = request.id);

    try {
      await _firestoreService.approveJoinRequest(
        actorUid: user.uid,
        requestId: request.id,
      );

      _hasChanged = true;
      await _refresh();

      if (!mounted) {
        return;
      }

      _showSnackBar('${request.userName} has been approved and added.');
    } catch (error, stackTrace) {
      debugPrint('Approve request failed: $error');
      debugPrint('Stack trace: $stackTrace');
      _showSnackBar(
        error is StateError ? error.message : 'Could not approve the request.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _processingRequestId = null);
      }
    }
  }

  Future<void> _rejectRequest(JoinRequestModel request) async {
    final user = _currentUser;
    if (user == null) {
      return;
    }

    setState(() => _processingRequestId = request.id);

    try {
      await _firestoreService.rejectJoinRequest(
        actorUid: user.uid,
        requestId: request.id,
      );

      _hasChanged = true;
      await _refresh();

      if (!mounted) {
        return;
      }

      _showSnackBar('${request.userName}\'s request has been rejected.');
    } catch (error, stackTrace) {
      debugPrint('Reject request failed: $error');
      debugPrint('Stack trace: $stackTrace');
      _showSnackBar(
        error is StateError ? error.message : 'Could not reject the request.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _processingRequestId = null);
      }
    }
  }

  Future<void> _deleteClub(Club club) async {
    final memberships = context.read<UserMembershipProvider>();
    final t = context.appTokens;
    final isLight = context.isLightMode;
    if (!memberships.isAppAdmin) {
      _showSnackBar('Only admins can delete clubs.', isError: true);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isLight ? t.surface : const Color(0xFF1A1A1A),
          title: const Text(
            'Delete Club',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            'Delete ${club.name}? This removes the club, its members, events, and notices.',
            style: TextStyle(
              color: isLight ? t.secondaryText : Colors.white.withOpacity(0.75),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Delete',
                style: TextStyle(color: Color(0xFF8B1A1A)),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await _firestoreService.deleteClub(clubId: club.id);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop('deleted');
    } catch (_) {
      _showSnackBar('Could not delete the club.', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? const Color(0xFF8B1A1A)
            : const Color(0xFF1F1F1F),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final memberships = context.watch<UserMembershipProvider>();
    final t = context.appTokens;
    final isLight = context.isLightMode;
    final isManager =
        memberships.isAppAdmin || memberships.isExecutive(widget.clubId);
    final isClubMember = memberships.isMember(widget.clubId);
    final isAllowed = isManager || isClubMember;

    if (memberships.isLoading && !memberships.hasLoaded) {
      return Scaffold(
        backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
        body: Center(
          child: CircularProgressIndicator(
            color: isLight ? t.accent : const Color(0xFFD4A017),
          ),
        ),
      );
    }

    if (!isAllowed) {
      if (!_didScheduleUnauthorizedPop) {
        _didScheduleUnauthorizedPop = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }

          if (_hasChanged) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Your club permissions changed.'),
                backgroundColor: Color(0xFF1F1F1F),
              ),
            );
            Navigator.of(context).pop('changed');
            return;
          }

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You do not have permission to manage this club.'),
              backgroundColor: Color(0xFF8B1A1A),
            ),
          );
          Navigator.of(context).maybePop();
        });
      }

      return Scaffold(
        backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
        body: Center(
          child: CircularProgressIndicator(
            color: isLight ? t.accent : const Color(0xFFD4A017),
          ),
        ),
      );
    }

    return WillPopScope(
      onWillPop: _handlePop,
      child: Scaffold(
        backgroundColor: isLight ? t.background : const Color(0xFF0D0D0D),
        appBar: AppBar(
          backgroundColor: isLight ? t.surface : const Color(0xFF111111),
          foregroundColor: isLight ? t.primaryText : Colors.white,
          title: const Text('Club Settings'),
        ),
        body: SafeArea(
          child: FutureBuilder<_ClubSettingsData>(
            future: _settingsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(
                    color: isLight ? t.accent : const Color(0xFFD4A017),
                  ),
                );
              }

              if (snapshot.hasError) {
                return _buildErrorState();
              }

              final data =
                  snapshot.data ??
                  _ClubSettingsData(
                    club: widget.initialClub,
                    members: const <ClubMember>[],
                    pendingRequests: const <JoinRequestModel>[],
                  );

              return RefreshIndicator(
                color: isLight ? t.accent : const Color(0xFFD4A017),
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  children: [
                    _buildClubOverview(data.club),
                    const SizedBox(height: 20),
                    _buildClubActionsSection(data.club, memberships),
                    const SizedBox(height: 20),
                    if (memberships.isAppAdmin)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _openEditClubForm(data.club),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isLight
                                ? t.accent
                                : const Color(0xFFD4A017),
                            foregroundColor: isLight
                                ? Colors.white
                                : Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('EDIT CLUB DETAILS'),
                        ),
                      ),
                    if (memberships.isAppAdmin) const SizedBox(height: 12),
                    if (memberships.isAppAdmin)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _deleteClub(data.club),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFFF9A9A),
                            side: const BorderSide(color: Color(0xFF8B1A1A)),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('DELETE CLUB'),
                        ),
                      ),
                    if (memberships.isAppAdmin) const SizedBox(height: 28),
                    if (isManager) ...[
                      _buildPendingRequestsSection(data.pendingRequests),
                      const SizedBox(height: 28),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Members',
                          style: TextStyle(
                            color: isLight ? t.primaryText : Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${data.members.length} listed',
                          style: TextStyle(
                            color: isLight ? t.accent : const Color(0xFFD4A017),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (data.members.isEmpty)
                      _buildEmptyState(
                        'No members were found for this club yet.',
                      )
                    else
                      ...data.members.map(
                        (member) => _buildMemberCard(
                          member: member,
                          members: data.members,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPendingRequestsSection(List<JoinRequestModel> requests) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Pending Requests',
              style: TextStyle(
                color: isLight ? t.primaryText : Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: requests.isEmpty
                    ? (isLight ? t.subtle : Colors.white.withOpacity(0.08))
                    : (isLight
                          ? t.accent.withOpacity(0.15)
                          : const Color(0xFFD4A017).withOpacity(0.12)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${requests.length}',
                style: TextStyle(
                  fontSize: 11,
                  color: requests.isEmpty
                      ? (isLight
                            ? t.secondaryText
                            : Colors.white.withOpacity(0.5))
                      : (isLight ? t.accent : const Color(0xFFD4A017)),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (requests.isEmpty)
          _buildEmptyState('No pending join requests.')
        else
          ...requests.map(_buildPendingRequestCard),
      ],
    );
  }

  Widget _buildClubActionsSection(
    Club club,
    UserMembershipProvider memberships,
  ) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    final canAddEvent =
        memberships.isAppAdmin || memberships.isExecutive(widget.clubId);
    final canAddNotice =
        memberships.isAppAdmin ||
        memberships.isExecutive(widget.clubId) ||
        memberships.isMember(widget.clubId);

    if (!canAddEvent && !canAddNotice) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Club Actions',
          style: TextStyle(
            color: isLight ? t.primaryText : Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        if (canAddEvent)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _openEventForm(club),
              style: OutlinedButton.styleFrom(
                foregroundColor: isLight ? t.primaryText : Colors.white,
                backgroundColor: isLight ? t.surface : const Color(0xFF1A1A1A),
                side: BorderSide(
                  color: isLight ? t.border : Colors.white.withOpacity(0.12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('ADD EVENT'),
            ),
          ),
        if (canAddEvent && canAddNotice) const SizedBox(height: 10),
        if (canAddNotice)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _openAnnouncementForm(club),
              style: OutlinedButton.styleFrom(
                foregroundColor: isLight ? t.primaryText : Colors.white,
                backgroundColor: isLight ? t.surface : const Color(0xFF1A1A1A),
                side: BorderSide(
                  color: isLight ? t.border : Colors.white.withOpacity(0.12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.campaign_outlined),
              label: const Text('ADD NOTICE'),
            ),
          ),
      ],
    );
  }

  Widget _buildPendingRequestCard(JoinRequestModel request) {
    final isProcessing = _processingRequestId == request.id;
    final t = context.appTokens;
    final isLight = context.isLightMode;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isLight ? t.surface : const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLight
              ? t.accent.withOpacity(0.3)
              : const Color(0xFFD4A017).withOpacity(0.15),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isLight ? t.subtle : const Color(0xFF252525),
              shape: BoxShape.circle,
              border: Border.all(
                color: isLight ? t.border : Colors.white.withOpacity(0.08),
              ),
            ),
            child: Center(
              child: Text(
                request.userAvatar,
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.userName.isNotEmpty ? request.userName : 'Unknown',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isLight ? t.primaryText : Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (request.userBranch.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    request.userBranch,
                    style: TextStyle(
                      fontSize: 11,
                      color: isLight
                          ? t.secondaryText
                          : Colors.white.withOpacity(0.45),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isProcessing)
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: isLight ? t.accent : const Color(0xFFD4A017),
              ),
            )
          else ...[
            IconButton(
              onPressed: () => _approveRequest(request),
              icon: const Icon(Icons.check_circle_outline),
              color: const Color(0xFF4CAF50),
              tooltip: 'Approve',
              iconSize: 26,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              padding: EdgeInsets.zero,
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: () => _rejectRequest(request),
              icon: const Icon(Icons.cancel_outlined),
              color: const Color(0xFFFF5252),
              tooltip: 'Reject',
              iconSize: 26,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              padding: EdgeInsets.zero,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildClubOverview(Club club) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isLight ? t.surface : const Color(0xFF151515),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isLight ? t.border : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Text(
            club.name,
            style: TextStyle(
              color: isLight ? t.primaryText : Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (club.tagline.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              club.tagline,
              style: TextStyle(
                color: isLight
                    ? t.secondaryText
                    : Colors.white.withOpacity(0.75),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildChip(club.category),
              if (club.founded.trim().isNotEmpty) _buildChip(club.founded),
              if (club.faculty.trim().isNotEmpty) _buildChip(club.faculty),
              if (club.location.trim().isNotEmpty) _buildChip(club.location),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isLight ? t.subtle : Colors.black.withOpacity(0.22),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isLight ? t.border : Colors.white.withOpacity(0.12),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isLight ? t.primaryText : Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildMemberCard({
    required ClubMember member,
    required List<ClubMember> members,
  }) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    final isUpdating = _updatingMemberId == member.id;
    final isExecutive = member.role.toLowerCase() == 'executive';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isLight ? t.surface : const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLight ? t.border : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isLight ? t.subtle : const Color(0xFF252525),
              shape: BoxShape.circle,
              border: Border.all(
                color: isLight ? t.border : Colors.white.withOpacity(0.08),
              ),
            ),
            child: Center(
              child: Text(member.avatar, style: const TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        member.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isLight ? t.primaryText : Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (member.id == _currentUser?.uid) ...[
                      const SizedBox(width: 8),
                      Text(
                        'You',
                        style: TextStyle(
                          fontSize: 11,
                          color: isLight
                              ? t.secondaryText
                              : Colors.white.withOpacity(0.45),
                        ),
                      ),
                    ],
                  ],
                ),
                if (member.branch.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    member.branch,
                    style: TextStyle(
                      fontSize: 11,
                      color: isLight
                          ? t.secondaryText
                          : Colors.white.withOpacity(0.45),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isExecutive
                  ? (isLight ? t.accent : const Color(0xFFD4A017)).withOpacity(
                      0.12,
                    )
                  : (isLight ? t.subtle : Colors.white.withOpacity(0.08)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              member.role,
              style: TextStyle(
                fontSize: 9,
                color: isExecutive
                    ? (isLight ? t.accent : const Color(0xFFD4A017))
                    : (isLight
                          ? t.secondaryText
                          : Colors.white.withOpacity(0.7)),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (context.watch<UserMembershipProvider>().isAppAdmin || context.watch<UserMembershipProvider>().isExecutive(widget.clubId))
            PopupMenuButton<String>(
              enabled: !isUpdating,
              color: isLight ? t.surface : const Color(0xFF1F1F1F),
              icon: isUpdating
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: isLight ? t.accent : const Color(0xFFD4A017),
                      ),
                    )
                  : Icon(
                      Icons.more_vert,
                      color: isLight ? t.primaryText : Colors.white,
                    ),
              onSelected: (value) {
                if (value == 'remove') {
                  _removeMember(member: member);
                } else {
                  _toggleRole(member: member, members: members);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  value: isExecutive ? 'member' : 'executive',
                  child: Text(
                    isExecutive ? 'Demote to Member' : 'Promote to Executive',
                    style: TextStyle(
                      color: isLight ? t.primaryText : Colors.white,
                    ),
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'remove',
                  child: Text(
                    'Remove from Club',
                    style: TextStyle(
                      color: const Color(0xFFFF5252),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 18),
      decoration: BoxDecoration(
        color: isLight ? t.surface : const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLight ? t.border : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          color: isLight ? t.secondaryText : Colors.white.withOpacity(0.6),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: Color(0xFFD4A017),
              size: 46,
            ),
            const SizedBox(height: 16),
            const Text(
              'Could not load club settings.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please verify the club document and membership data.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.55),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _refresh,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD4A017),
                foregroundColor: Colors.black,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClubSettingsData {
  const _ClubSettingsData({
    required this.club,
    required this.members,
    required this.pendingRequests,
  });

  final Club club;
  final List<ClubMember> members;
  final List<JoinRequestModel> pendingRequests;
}
