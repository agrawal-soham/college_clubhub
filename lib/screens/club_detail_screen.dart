import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/announcement_model.dart';
import '../models/club_detail_model.dart';
import '../models/club_member_model.dart';
import '../models/club_model.dart';
import '../models/event_model.dart';
import '../providers/user_membership_provider.dart';
import '../services/firestore_service.dart';
import 'announcement_form_screen.dart';
import 'club_settings_screen.dart';
import 'event_form_screen.dart';
import '../widgets/role_gate.dart';

class ClubDetailScreen extends StatefulWidget {
  final Club club;

  const ClubDetailScreen({super.key, required this.club});

  @override
  State<ClubDetailScreen> createState() => _ClubDetailScreenState();
}

class _ClubDetailScreenState extends State<ClubDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  late Future<ClubDetailData> _detailFuture;
  bool _isMembershipActionInProgress = false;

  @override
  void initState() {
    super.initState();
    _detailFuture = _firestoreService.getClubDetail(widget.club);
  }

  Future<void> _refresh() async {
    final future = _firestoreService.getClubDetail(widget.club);
    setState(() {
      _detailFuture = future;
    });
    try {
      await future;
    } catch (_) {}
  }

  Future<void> _handleMembershipAction(String clubId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnackBar('Please log in to manage club membership.', isError: true);
      return;
    }

    final memberships = context.read<UserMembershipProvider>();
    final wasMember = memberships.isMember(clubId);
    final hadPending = memberships.hasPendingRequest(clubId);
    final previousRole = memberships.roleInClub(clubId);

    setState(() => _isMembershipActionInProgress = true);

    try {
      if (wasMember) {
        memberships.setOptimisticRole(clubId: clubId, role: null);
        await _firestoreService.leaveClub(actorUid: user.uid, clubId: clubId);
        await memberships.refresh();
        await _refresh();
        if (mounted) _showSnackBar('You left the club.');
      } else if (hadPending) {
        memberships.setOptimisticPending(clubId: clubId, pending: false);
        await _firestoreService.cancelJoinRequest(
          actorUid: user.uid,
          clubId: clubId,
        );
        await memberships.refresh();
        if (mounted) _showSnackBar('Join request cancelled.');
      } else {
        memberships.setOptimisticPending(clubId: clubId, pending: true);
        await _firestoreService.submitJoinRequest(
          actorUid: user.uid,
          clubId: clubId,
        );
        await memberships.refresh();
        if (mounted) _showSnackBar('Join request sent! Waiting for approval.');
      }
    } catch (e, stackTrace) {
      debugPrint('Membership action failed: $e');
      debugPrint('Stack trace: $stackTrace');
      memberships.setOptimisticRole(clubId: clubId, role: previousRole);
      memberships.setOptimisticPending(clubId: clubId, pending: hadPending);
      if (mounted) {
        final errorMsg = wasMember
            ? 'Could not leave the club.'
            : hadPending
            ? 'Could not cancel the request.'
            : 'Could not send join request.';
        _showSnackBar(errorMsg, isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isMembershipActionInProgress = false);
      }
    }
  }

  Future<void> _openEventForm({required Club club, Event? event}) async {
    final memberships = context.read<UserMembershipProvider>();
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<UserMembershipProvider>.value(
          value: memberships,
          child: EventFormScreen(
            clubId: club.id,
            clubName: club.name,
            defaultEmoji: club.emoji,
            existingEvent: event,
          ),
        ),
      ),
    );

    if (result != null) {
      await _refresh();
      if (mounted) {
        final message = switch (result) {
          'created' => 'Event created.',
          'updated' => 'Event updated.',
          'deleted' => 'Event deleted.',
          _ => 'Event changed.',
        };
        _showSnackBar(message);
      }
    }
  }

  Future<void> _openAnnouncementForm({required Club club}) async {
    final memberships = context.read<UserMembershipProvider>();
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<UserMembershipProvider>.value(
          value: memberships,
          child: AnnouncementFormScreen(
            clubId: club.id,
            clubName: club.name,
            defaultEmoji: club.emoji,
          ),
        ),
      ),
    );

    if (result != null && mounted) {
      final message = switch (result) {
        'created' => 'Announcement created.',
        'updated' => 'Announcement updated.',
        'deleted' => 'Announcement deleted.',
        _ => 'Announcement changed.',
      };
      _showSnackBar(message);
    }
  }

  Future<void> _openSettings({required Club club}) async {
    final memberships = context.read<UserMembershipProvider>();
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<UserMembershipProvider>.value(
          value: memberships,
          child: ClubSettingsScreen(clubId: club.id, initialClub: club),
        ),
      ),
    );

    if (result == null) {
      return;
    }

    if (result == 'deleted') {
      if (!mounted) {
        return;
      }
      Navigator.pop(context, 'deleted');
      return;
    }

    await _refresh();

    if (!mounted) {
      return;
    }

    _showSnackBar('Club settings updated.');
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
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0D0D),
        body: SafeArea(
          child: FutureBuilder<ClubDetailData>(
            future: _detailFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: Color(0xFFD4A017)),
                );
              }

              if (snapshot.hasError) {
                return _buildErrorState();
              }

              final detail =
                  snapshot.data ??
                  ClubDetailData(
                    club: widget.club,
                    members: const <ClubMember>[],
                    upcomingEvents: const <Event>[],
                    pastEvents: const <Event>[],
                    notices: const <Announcement>[],
                  );
              final memberships = context.watch<UserMembershipProvider>();

              return Column(
                children: [
                  _buildTopBar(context, detail.club),
                  Expanded(
                    child: RefreshIndicator(
                      color: const Color(0xFFD4A017),
                      onRefresh: _refresh,
                      child: Column(
                        children: [
                          _buildHero(detail, memberships),
                          Container(
                            color: const Color(0xFF111111),
                            child: const TabBar(
                              indicatorColor: Color(0xFFD4A017),
                              labelColor: Color(0xFFD4A017),
                              unselectedLabelColor: Color(0xFF777777),
                              tabs: [
                                Tab(text: 'About'),
                                Tab(text: 'Members'),
                                Tab(text: 'Events'),
                                Tab(text: 'Notices'),
                              ],
                            ),
                          ),
                          Expanded(
                            child: TabBarView(
                              children: [
                                _buildScrollChild(
                                  _buildAboutTab(
                                    detail.club,
                                    detail.members,
                                  ),
                                ),
                                _buildScrollChild(
                                  _buildMembersTab(detail.members),
                                ),
                                _buildScrollChild(
                                  _buildEventsTab(
                                    detail.club,
                                    detail.upcomingEvents,
                                    detail.pastEvents,
                                  ),
                                ),
                                _buildScrollChild(
                                  _buildNoticesTab(detail.notices),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, Club club) {
    final memberships = context.watch<UserMembershipProvider>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFF1F1F1F),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: const Icon(
                Icons.arrow_back,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              club.name,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (memberships.isAppAdmin || memberships.isExecutive(club.id))
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: GestureDetector(
                onTap: () => _openSettings(club: club),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F1F1F),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: const Icon(
                    Icons.settings_outlined,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          GestureDetector(
            onTap: _refresh,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFF1F1F1F),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: const Icon(Icons.refresh, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(ClubDetailData detail, UserMembershipProvider memberships) {
    final club = detail.club;
    final role = memberships.roleInClub(club.id);
    final isMember = memberships.isMember(club.id);
    final hasPending = memberships.hasPendingRequest(club.id);
    final roleLabel = memberships.isAppAdmin
        ? 'App Admin'
        : isMember
        ? (role ?? 'Member')
        : hasPending
        ? 'Request Pending'
        : 'Not Joined';
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: club.bannerGradient),
            ),
          ),
        ),
        if (club.imageAssetPath != null)
          Positioned.fill(
            child: Opacity(
              opacity: 0.35,
              child: Image.asset(club.imageAssetPath!, fit: BoxFit.cover),
            ),
          ),
        if (club.imageAssetPath != null)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.9),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.4, 1.0],
                ),
              ),
            ),
          ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            children: [
              Text(club.emoji, style: const TextStyle(fontSize: 46)),
          const SizedBox(height: 8),
          Text(
            club.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          if (club.tagline.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              club.tagline,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withOpacity(0.75),
                letterSpacing: 1.8,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              _buildHeroStat('Members', '${club.memberCount}'),
              _buildHeroStat('Upcoming', '${detail.upcomingEvents.length}'),
              _buildHeroStat('Past', '${detail.pastEvents.length}'),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                ),
                child: Text(
                  roleLabel,
                  style: TextStyle(
                    color: hasPending && !isMember
                        ? const Color(0xFFFFD54F)
                        : Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: _isMembershipActionInProgress
                    ? null
                    : () => _handleMembershipAction(club.id),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isMember
                      ? Colors.white.withOpacity(0.12)
                      : hasPending
                      ? Colors.white.withOpacity(0.12)
                      : const Color(0xFFD4A017),
                  foregroundColor: isMember || hasPending
                      ? Colors.white
                      : Colors.black,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                child: _isMembershipActionInProgress
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: isMember || hasPending
                              ? Colors.white
                              : Colors.black,
                        ),
                      )
                    : Text(
                        isMember
                            ? 'LEAVE CLUB'
                            : hasPending
                            ? 'CANCEL REQUEST'
                            : 'REQUEST TO JOIN',
                      ),
              ),
              RoleGate(
                clubId: club.id,
                requiredRole: AccessRole.executive,
                child: OutlinedButton.icon(
                  onPressed: () => _openEventForm(club: club),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withOpacity(0.2)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text('ADD EVENT'),
                ),
              ),
              RoleGate(
                clubId: club.id,
                requiredRole: AccessRole.member,
                child: OutlinedButton.icon(
                  onPressed: () => _openAnnouncementForm(club: club),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withOpacity(0.2)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.campaign_outlined, size: 18),
                  label: const Text('ADD NOTICE'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  ],
);
}

  Widget _buildHeroStat(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScrollChild(Widget child) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: child,
    );
  }

  Widget _buildAboutTab(
    Club club,
    List<ClubMember> members,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                club.description.trim().isEmpty
                    ? 'No club description was found in Firestore.'
                    : club.description,
                style: TextStyle(
                  fontSize: 13.5,
                  color: Colors.white.withOpacity(0.75),
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (club.founded.trim().isNotEmpty) _buildChip(club.founded),
                  if (club.faculty.trim().isNotEmpty) _buildChip(club.faculty),
                  if (club.location.trim().isNotEmpty)
                    _buildChip(club.location),
                  _buildChip(club.category),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _buildSectionHeader('Core Team', '${members.length} listed'),
        const SizedBox(height: 12),
        if (members.isEmpty)
          _buildEmptyState('No members listed yet.')
        else
          SizedBox(
            height: 94,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: members.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) =>
                  _buildMemberAvatarCard(members[index]),
            ),
          ),
      ],
    );
  }

  Widget _buildMembersTab(List<ClubMember> members) {
    if (members.isEmpty) {
      return _buildEmptyState('No members listed yet.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: members.map(_buildMemberListCard).toList(),
    );
  }

  Widget _buildEventsTab(
    Club club,
    List<Event> upcomingEvents,
    List<Event> pastEvents,
  ) {
    if (upcomingEvents.isEmpty && pastEvents.isEmpty) {
      return _buildEmptyState('No events recorded for this club.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Events', '${upcomingEvents.length + pastEvents.length} total'),
        const SizedBox(height: 12),
        if (upcomingEvents.isNotEmpty) ...[
          Text(
            'Upcoming',
            style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.7)),
          ),
          const SizedBox(height: 8),
          ...upcomingEvents.map((event) => _buildUpcomingEventCard(club, event)),
        ],
        if (pastEvents.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Past',
            style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.7)),
          ),
          const SizedBox(height: 8),
          ...pastEvents.map((event) => _buildPastEventCard(club, event)),
        ],
      ],
    );
  }

  Widget _buildNoticesTab(List<Announcement> notices) {
    if (notices.isEmpty) {
      return _buildEmptyState('No notices issued yet.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Notices', '${notices.length} total'),
        const SizedBox(height: 12),
        ...notices.map(_buildNoticeCard),
      ],
    );
  }

  Widget _buildSectionHeader(String title, String action) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          action,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFFD4A017),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: Colors.white.withOpacity(0.7),
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildMemberAvatarCard(ClubMember member) {
    return SizedBox(
      width: 74,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFF1F1F1F),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Center(
              child: Text(member.avatar, style: const TextStyle(fontSize: 22)),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            member.shortName,
            style: TextStyle(
              fontSize: 10,
              color: Colors.white.withOpacity(0.7),
            ),
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            member.role,
            style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(0.4)),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildMemberListCard(ClubMember member) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF252525),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.08)),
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
                Text(
                  member.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                if (member.branch.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    member.branch,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withOpacity(0.45),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFD4A017).withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              member.role,
              style: const TextStyle(
                fontSize: 9,
                color: Color(0xFFD4A017),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingEventCard(Club club, Event event) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            event.accentColor.withOpacity(0.55),
            const Color(0xFF1A1A1A),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 54,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Text(
                    event.shortDate.split(' ').first,
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    event.shortDate.split(' ').last,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${event.timeLabel} · ${event.venue}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withOpacity(0.55),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    event.tag,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFFD4A017),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            RoleGate(
              clubId: club.id,
              requiredRole: AccessRole.executive,
              child: IconButton(
                onPressed: () => _openEventForm(club: club, event: event),
                icon: const Icon(Icons.edit_outlined, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPastEventCard(Club club, Event event) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  event.title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                event.longDate,
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.white.withOpacity(0.45),
                ),
              ),
              RoleGate(
                clubId: club.id,
                requiredRole: AccessRole.executive,
                child: IconButton(
                  onPressed: () => _openEventForm(club: club, event: event),
                  icon: const Icon(Icons.edit_outlined, color: Colors.white),
                ),
              ),
            ],
          ),
          if (event.description.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              event.description,
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withOpacity(0.6),
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            event.tag,
            style: TextStyle(
              fontSize: 10,
              color: event.accentColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoticeCard(Announcement notice) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(notice.emoji, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  notice.tag,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: notice.tagColor,
                  ),
                ),
              ),
              Text(
                notice.relativeTime,
                style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.5)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            notice.message,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withOpacity(0.75),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 18),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.6)),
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
              'Could not load club details.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please verify the club document and related Firestore data.',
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
