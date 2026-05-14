import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/announcement_model.dart';
import '../models/club_model.dart';
import '../models/event_model.dart';
import '../models/home_data_model.dart';
import '../models/user_model.dart';
import '../providers/user_membership_provider.dart';
import '../services/firestore_service.dart';
import '../utils/app_formatters.dart'; //unused
import '../widgets/role_gate.dart';
import 'announcement_form_screen.dart';
import 'club_detail_screen.dart';
import 'club_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  int _selectedIndex = 0;
  late Future<HomeData> _homeFuture;
  late Future<List<Announcement>> _announcementsFuture;

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _homeFuture = _loadHomeData();
    _announcementsFuture = _loadAnnouncements();
  }

  Future<HomeData> _loadHomeData() {
    final user = _currentUser;
    if (user == null) {
      return Future.value(
        const HomeData(
          joinedClubs: <Club>[],
          upcomingEvents: <Event>[],
          announcements: <Announcement>[],
        ),
      );
    }

    return _firestoreService.getHomeData(user.uid);
  }

  Future<List<Announcement>> _loadAnnouncements() {
    final user = _currentUser;
    if (user == null) {
      return Future.value(<Announcement>[]);
    }
    return _firestoreService.getAnnouncements(viewerUid: user.uid);
  }

  Future<void> _refreshHome() async {
    final future = _loadHomeData();
    setState(() {
      _homeFuture = future;
    });
    try {
      await future;
    } catch (_) {}
  }

  Future<void> _refreshAnnouncements() async {
    final future = _loadAnnouncements();
    setState(() {
      _announcementsFuture = future;
    });
    try {
      await future;
    } catch (_) {}
  }

  Future<void> _openAnnouncementForm(Announcement announcement) async {
    final memberships = context.read<UserMembershipProvider>();
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<UserMembershipProvider>.value(
          value: memberships,
          child: AnnouncementFormScreen(
            clubId: announcement.clubId,
            clubName: announcement.clubName,
            defaultEmoji: announcement.emoji,
            existingAnnouncement: announcement,
          ),
        ),
      ),
    );

    if (result != null) {
      await _refreshHome();
      await _refreshAnnouncements();
      if (mounted) {
        final message = switch (result) {
          'created' => 'Announcement created.',
          'updated' => 'Announcement updated.',
          'deleted' => 'Announcement deleted.',
          _ => 'Announcement changed.',
        };
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: const Color(0xFF1F1F1F),
          ),
        );
      }
    }
  }

  String _resolveDisplayName(UserModel? profile) {
    final profileName = (profile?.name ?? '').trim();
    if (profileName.isNotEmpty) {
      return profileName;
    }

    final authName = (_currentUser?.displayName ?? '').trim();
    if (authName.isNotEmpty) {
      return authName;
    }

    final email = (_currentUser?.email ?? '').trim();
    if (email.isNotEmpty) {
      return email.split('@').first;
    }

    return 'ClubHub Member';
  }

  String _resolveAvatarText(UserModel? profile) {
    final source = _resolveDisplayName(profile).trim();
    return source.isEmpty ? '?' : source[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(0.07), width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) => setState(() => _selectedIndex = index),
          backgroundColor: Colors.transparent,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFFD4A017),
          unselectedItemColor: const Color(0xFF555555),
          selectedFontSize: 10,
          unselectedFontSize: 10,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.groups_outlined),
              activeIcon: Icon(Icons.groups),
              label: 'Clubs',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_outlined),
              activeIcon: Icon(Icons.calendar_month),
              label: 'Events',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.campaign_outlined),
              activeIcon: Icon(Icons.campaign),
              label: 'Notices',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_selectedIndex == 1) {
      return const ClubScreen();
    }

    if (_selectedIndex == 3) {
      return _buildNoticesScreen();
    }

    if (_selectedIndex == 4) {
      return const ProfileScreen();
    }

    return FutureBuilder<HomeData>(
      future: _homeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFD4A017)),
          );
        }

        if (snapshot.hasError) {
          return _buildErrorState();
        }

        final data =
            snapshot.data ??
            const HomeData(
              joinedClubs: <Club>[],
              upcomingEvents: <Event>[],
              announcements: <Announcement>[],
            );

        return SafeArea(
          child: RefreshIndicator(
            color: const Color(0xFFD4A017),
            onRefresh: _refreshHome,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                _buildSectionHeader(
                  'My Clubs',
                  'Explore All',
                  () => setState(() => _selectedIndex = 1),
                ),
                const SizedBox(height: 14),
                _buildMyClubs(data.joinedClubs),
                const SizedBox(height: 28),
                _buildSectionHeader('Upcoming Events', '', null),
                const SizedBox(height: 14),
                _buildEvents(data.upcomingEvents),
                const SizedBox(height: 28),
                _buildSectionHeader('Announcements', '', null),
                const SizedBox(height: 14),
                _buildAnnouncements(data.announcements),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNoticesScreen() {
    return FutureBuilder<List<Announcement>>(
      future: _announcementsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFD4A017)),
          );
        }

        if (snapshot.hasError) {
          return _buildErrorState();
        }

        final announcements = snapshot.data ?? <Announcement>[];
        final memberships = context.watch<UserMembershipProvider>();
        final hasMemberships = memberships.roleByClubId.isNotEmpty;

        return SafeArea(
          child: RefreshIndicator(
            color: const Color(0xFFD4A017),
            onRefresh: _refreshAnnouncements,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Notices',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    if (hasMemberships)
                      TextButton.icon(
                        onPressed: memberships.isLoading
                            ? null
                            : _showAnnouncementClubPicker,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFD4A017),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('Create'),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildAnnouncements(announcements),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAnnouncementClubPicker() async {
    final user = _currentUser;
    if (user == null) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You need to sign in first.'),
          backgroundColor: Color(0xFF8B1A1A),
        ),
      );
      return;
    }

    final memberships = context.read<UserMembershipProvider>();
    final clubs = await _firestoreService.getUserClubs(user.uid);
    if (clubs.isEmpty) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Join a club to create notices.'),
          backgroundColor: Color(0xFF8B1A1A),
        ),
      );
      return;
    }

    clubs.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final selectedClub = await showModalBottomSheet<Club>(
      context: context,
      backgroundColor: const Color(0xFF151515),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Choose Club',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: clubs.length,
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, color: Colors.white.withOpacity(0.08)),
                  itemBuilder: (context, index) {
                    final club = clubs[index];
                    return ListTile(
                      title: Text(
                        club.name,
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        club.tagline,
                        style: TextStyle(color: Colors.white.withOpacity(0.45)),
                      ),
                      onTap: () => Navigator.pop(context, club),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );

    if (!mounted || selectedClub == null) {
      return;
    }

    await _openAnnouncementFormFromClub(
      club: selectedClub,
      memberships: memberships,
    );
  }

  Future<void> _openAnnouncementFormFromClub({
    required Club club,
    required UserMembershipProvider memberships,
  }) async {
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

    if (result != null) {
      await _refreshHome();
      await _refreshAnnouncements();
      if (mounted) {
        final message = switch (result) {
          'created' => 'Announcement created.',
          'updated' => 'Announcement updated.',
          'deleted' => 'Announcement deleted.',
          _ => 'Announcement changed.',
        };
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: const Color(0xFF1F1F1F),
          ),
        );
      }
    }
  }

  Widget _buildHeader() {
    return StreamBuilder<UserModel?>(
      stream: _currentUser == null
          ? null
          : _firestoreService.streamUser(_currentUser!.uid),
      builder: (context, snapshot) {
        final displayName = _resolveDisplayName(snapshot.data);
        final avatarText = _resolveAvatarText(snapshot.data);

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.5),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Hi, $displayName',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFD4A017),
                  ),
                ),
              ],
            ),
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFFD4A017), Color(0xFF8B1A1A)],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: CircleAvatar(
                  backgroundColor: const Color(0xFF1F1F1F),
                  child: Text(
                    avatarText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSectionHeader(
    String title,
    String actionLabel,
    VoidCallback? onTap,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        if (actionLabel.isNotEmpty && onTap != null)
          GestureDetector(
            onTap: onTap,
            child: Text(
              actionLabel,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFFD4A017),
                letterSpacing: 1,
              ),
            ),
          )
        else
          const SizedBox.shrink(),
      ],
    );
  }

  Widget _buildMyClubs(List<Club> clubs) {
    if (clubs.isEmpty) {
      return _buildEmptyState(
        icon: Icons.group_outlined,
        title: 'You have not joined any clubs yet.',
        message: 'Join a club to see it appear on your Home screen.',
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.35,
      ),
      itemCount: clubs.length,
      itemBuilder: (context, index) {
        final club = clubs[index];
        final isExecutive = club.role.toLowerCase() == 'executive';

        return GestureDetector(
          onTap: () async {
            final memberships = context.read<UserMembershipProvider>();
            final result = await Navigator.push<String>(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    ChangeNotifierProvider<UserMembershipProvider>.value(
                      value: memberships,
                      child: ClubDetailScreen(club: club),
                    ),
              ),
            );

            if (result != null) {
              await _refreshHome();
            }
          },
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: club.cardGradient),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.07)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isExecutive
                              ? const Color(0xFFD4A017).withOpacity(0.2)
                              : Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          club.role,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: isExecutive
                                ? const Color(0xFFD4A017)
                                : Colors.white.withOpacity(0.7),
                          ),
                        ),
                      ),
                      Text(club.emoji, style: const TextStyle(fontSize: 26)),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    club.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${club.memberCount} members',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white.withOpacity(0.45),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEvents(List<Event> events) {
    if (events.isEmpty) {
      return _buildEmptyState(
        icon: Icons.event_busy_outlined,
        title: 'No upcoming events found.',
        message: 'Add event documents in Firestore to populate this section.',
      );
    }

    return SizedBox(
      height: 190,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: events.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final event = events[index];
          return Container(
            width: 210,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.07)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 96,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        event.accentColor.withOpacity(0.85),
                        event.accentColor.withOpacity(0.5),
                      ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -10,
                        bottom: -10,
                        child: Text(
                          event.emoji,
                          style: TextStyle(
                            fontSize: 70,
                            color: Colors.white.withOpacity(0.15),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            event.shortDate,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFFD4A017),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Text(
                          event.emoji,
                          style: const TextStyle(fontSize: 36),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    color: const Color(0xFF1F1F1F),
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.clubName,
                          style: const TextStyle(
                            fontSize: 9,
                            color: Color(0xFFD4A017),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          event.title,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${event.timeLabel} · ${event.venue}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.white.withOpacity(0.45),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAnnouncements(List<Announcement> announcements) {
    if (announcements.isEmpty) {
      return _buildEmptyState(
        icon: Icons.campaign_outlined,
        title: 'No announcements found.',
        message:
            'Add announcement documents in Firestore to populate this section.',
      );
    }

    return Column(
      children: announcements.map((announcement) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _showAnnouncementDetails(announcement),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F1F1F),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.06)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Text(
                                announcement.emoji,
                                style: const TextStyle(fontSize: 16),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  announcement.clubName,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              announcement.relativeTime,
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.white.withOpacity(0.35),
                              ),
                            ),
                            RoleGate(
                              clubId: announcement.clubId,
                              requiredRole: AccessRole.member,
                              child: IconButton(
                                onPressed: () =>
                                    _openAnnouncementForm(announcement),
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      announcement.message,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.6),
                        height: 1.5,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: announcement.tagColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: announcement.tagColor.withOpacity(0.3),
                            ),
                          ),
                          child: Text(
                            announcement.tag,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: announcement.tagColor.withOpacity(0.9),
                            ),
                          ),
                        ),
                        if (announcement.isClubMembersOnly)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD4A017).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFFD4A017).withOpacity(0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.lock_outline,
                                  size: 11,
                                  color: const Color(0xFFD4A017)
                                      .withOpacity(0.95),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Members only',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFD4A017)
                                        .withOpacity(0.95),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _showAnnouncementDetails(Announcement announcement) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final hasLink = announcement.link.trim().isNotEmpty;
        final hasScanner = announcement.scanner.trim().isNotEmpty;
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          title: Row(
            children: [
              Text(announcement.emoji, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  announcement.clubName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  announcement.message,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    height: 1.5,
                    fontSize: 13,
                  ),
                ),
                // if (announcement.visibleUntil != null) ...[
                //   const SizedBox(height: 14),
                //   Text(
                //     'Home feed through ${formatLongDate(announcement.visibleUntil!)}',
                //     style: TextStyle(
                //       color: Colors.white.withOpacity(0.5),
                //       fontSize: 12,
                //     ),
                //   ),
                // ] else ...[
                //   const SizedBox(height: 14),
                //   Text(
                //     'Home feed: no end date',
                //     style: TextStyle(
                //       color: Colors.white.withOpacity(0.5),
                //       fontSize: 12,
                //     ),
                //   ),
                // ],
                if (hasLink) ...[
                  const SizedBox(height: 16),
                  _buildAnnouncementAction(
                    label: 'Open link',
                    value: announcement.link,
                    icon: Icons.link_outlined,
                    onTap: () => _openExternalLink(announcement.link),
                  ),
                ],
                if (hasScanner) ...[
                  const SizedBox(height: 10),
                  _buildAnnouncementAction(
                    label: 'Open scanner',
                    value: announcement.scanner,
                    icon: Icons.qr_code_scanner_outlined,
                    onTap: () => _openExternalLink(announcement.scanner),
                  ),
                ],
                const SizedBox(height: 8),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Close',
                style: TextStyle(color: Color(0xFFD4A017)),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAnnouncementAction({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFFD4A017), size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.95),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.55),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.open_in_new_outlined,
              color: Colors.white.withOpacity(0.5),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openExternalLink(String rawUrl) async {
    final normalized = _normalizeUrl(rawUrl);
    if (normalized == null) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This link looks invalid.'),
          backgroundColor: Color(0xFF8B1A1A),
        ),
      );
      return;
    }

    final success = await launchUrl(
      normalized,
      mode: LaunchMode.externalApplication,
    );
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the link.'),
          backgroundColor: Color(0xFF8B1A1A),
        ),
      );
    }
  }

  Uri? _normalizeUrl(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    Uri? uri = Uri.tryParse(trimmed);
    if (uri == null) {
      return null;
    }
    if (!uri.hasScheme) {
      uri = Uri.tryParse('https://$trimmed');
    }
    if (uri == null) {
      return null;
    }
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      return null;
    }
    return uri;
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFFD4A017), size: 30),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withOpacity(0.4),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                color: Color(0xFFD4A017),
                size: 48,
              ),
              const SizedBox(height: 16),
              const Text(
                'Could not load data.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Please check your Firestore data and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.55),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _refreshHome,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD4A017),
                  foregroundColor: Colors.black,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
