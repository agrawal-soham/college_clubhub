import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/theme_provider.dart';
import '../models/announcement_model.dart';
import '../models/club_model.dart';
import '../models/event_model.dart';
import '../models/home_data_model.dart';
import '../models/user_model.dart';
import '../providers/user_membership_provider.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../utils/app_formatters.dart';
import '../utils/theme.dart';
import '../widgets/role_gate.dart';
import '../widgets/glass_card.dart';
import '../widgets/neon_background.dart';
import '../widgets/interview_live_banner.dart';
import 'announcement_form_screen.dart';
import 'club_detail_screen.dart';
import 'club_screen.dart';
import 'events_screen.dart';
import 'profile_screen.dart';

enum _NoticeFilter { all, myClubs, membersOnly, expiringSoon }

enum _NoticeSort { newest, oldest, expiringSoon }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialSelectedIndex = 0});

  final int initialSelectedIndex;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _noticeSearchController = TextEditingController();
  int _selectedIndex = 0;
  late Future<HomeData> _homeFuture;
  late Future<List<Announcement>> _announcementsFuture;
  DateTime? _announcementsLastUpdatedAt;
  String _noticeSearchQuery = '';
  final Set<String> _expandedAnnouncementIds = {};
  _NoticeFilter _selectedNoticeFilter = _NoticeFilter.all;
  _NoticeSort _selectedNoticeSort = _NoticeSort.newest;

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialSelectedIndex;
    _homeFuture = _loadHomeData();
    _announcementsFuture = _loadAnnouncements();
    NotificationService.instance.homeTabIndexNotifier.addListener(_handleHomeTabIndexChange);

    final requestedIndex = NotificationService.instance.homeTabIndexNotifier.value;
    if (requestedIndex != null) {
      _selectedIndex = requestedIndex;
      NotificationService.instance.homeTabIndexNotifier.value = null;
    }
  }

  @override
  void dispose() {
    NotificationService.instance.homeTabIndexNotifier.removeListener(_handleHomeTabIndexChange);
    _noticeSearchController.dispose();
    super.dispose();
  }

  void _handleHomeTabIndexChange() {
    final requestedIndex = NotificationService.instance.homeTabIndexNotifier.value;
    if (requestedIndex == null || !mounted) {
      return;
    }
    setState(() => _selectedIndex = requestedIndex);
    NotificationService.instance.homeTabIndexNotifier.value = null;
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
    return _firestoreService.getAnnouncements(viewerUid: user.uid).then((
      items,
    ) {
      _announcementsLastUpdatedAt = DateTime.now();
      return items;
    });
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
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Scaffold(
      backgroundColor: Colors.transparent,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isLight ? t.surface : const Color(0xFF111111).withOpacity(0.8),
          border: Border(
            top: BorderSide(
              color: isLight ? t.border : Colors.white.withOpacity(0.07),
              width: 1,
            ),
          ),
        ),
        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: (index) => setState(() => _selectedIndex = index),
              backgroundColor: Colors.transparent,
              elevation: 0,
              type: BottomNavigationBarType.fixed,
              selectedItemColor: isLight ? t.accent : const Color(0xFFD4A017),
              unselectedItemColor: isLight ? t.secondaryText : const Color(0xFF555555),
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
        ),
      ),
      body: NeonBackground(
        child: Stack(
          children: [
            _buildBody(),
            const InterviewLiveBanner(),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_selectedIndex == 1) {
      return const ClubScreen();
    }

    if (_selectedIndex == 2) {
      return const EventsScreen();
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
        final filteredAnnouncements = _applyNoticeFilters(
          announcements: announcements,
          memberships: memberships,
        );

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
                    const Text(
                      'Notices',
                      style: TextStyle(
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
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      _announcementsLastUpdatedAt == null
                          ? 'Updated just now'
                          : 'Updated ${formatRelativeTimeLong(_announcementsLastUpdatedAt!)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withOpacity(0.45),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${filteredAnnouncements.length} shown',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withOpacity(0.4),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildNoticeSearchField(),
                const SizedBox(height: 12),
                _buildNoticeControls(),
                const SizedBox(height: 14),
                _buildAnnouncementList(
                  filteredAnnouncements,
                  hasMemberships: hasMemberships,
                  isFiltered:
                      _selectedNoticeFilter != _NoticeFilter.all ||
                      _selectedNoticeSort != _NoticeSort.newest ||
                      _noticeSearchQuery.trim().isNotEmpty,
                ),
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
    if (!mounted) {
      return;
    }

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
                  separatorBuilder: (context, index) =>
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
        final t = context.appTokens;
        final isLight = context.isLightMode;

        final themeController = context.watch<ThemeController>();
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
                    color: isLight
                        ? t.secondaryText
                        : Colors.white.withOpacity(0.5),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Hi, $displayName',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isLight ? t.primaryText : const Color(0xFFD4A017),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    themeController.setDarkMode(!themeController.isDarkMode);
                  },
                  tooltip: themeController.isDarkMode
                      ? 'Switch to light theme'
                      : 'Switch to dark theme',
                  icon: Icon(
                    themeController.isDarkMode
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    color: isLight ? t.accent : const Color(0xFFD4A017),
                  ),
                ),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isLight ? t.accent : const Color(0xFFD4A017),
                      width: 2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: CircleAvatar(
                      backgroundColor: isLight
                          ? t.inputBackground
                          : const Color(0xFF1F1F1F),
                      child: Text(
                        avatarText,
                        style: TextStyle(
                          color: isLight ? t.primaryText : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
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
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: isLight ? t.primaryText : Colors.white,
          ),
        ),
        if (actionLabel.isNotEmpty && onTap != null)
          GestureDetector(
            onTap: onTap,
            child: Text(
              actionLabel,
              style: TextStyle(
                fontSize: 11,
                color: isLight ? t.accent : const Color(0xFFD4A017),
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
          child: GlassCard(
            padding: const EdgeInsets.all(14),
            borderRadius: 18,
            backgroundGradient: club.cardGradient,
            imageAssetPath: club.imageAssetPath,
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
                  ],
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        club.name,
                        textAlign: TextAlign.center,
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
              ],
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
        separatorBuilder: (context, index) => const SizedBox(width: 14),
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
    return _buildAnnouncementList(
      announcements,
      hasMemberships: context
          .watch<UserMembershipProvider>()
          .roleByClubId
          .isNotEmpty,
      isFiltered: false,
    );
  }

  Widget _buildAnnouncementList(
    List<Announcement> announcements, {
    required bool hasMemberships,
    required bool isFiltered,
  }) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    if (announcements.isEmpty) {
      return _buildEmptyState(
        icon: Icons.campaign_outlined,
        title: isFiltered
            ? 'No notices match these filters.'
            : 'No notices yet.',
        message: isFiltered
            ? 'Try a different search, filter, or sort to find more notices.'
            : 'Join a club to see member notices or create one for your community.',
        actions: [
          _EmptyStateAction(
            label: 'Join a club',
            onTap: () => setState(() => _selectedIndex = 1),
          ),
          if (hasMemberships)
            _EmptyStateAction(
              label: 'Create notice',
              onTap: _showAnnouncementClubPicker,
              isPrimary: true,
            ),
        ],
      );
    }

    return Column(
      children: announcements.map((announcement) {
        final isExpanded = _expandedAnnouncementIds.contains(announcement.id);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                setState(() {
                  if (isExpanded) {
                    _expandedAnnouncementIds.remove(announcement.id);
                  } else {
                    _expandedAnnouncementIds.add(announcement.id);
                  }
                });
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isLight ? t.surface : const Color(0xFF1F1F1F),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isLight ? t.border : Colors.white.withOpacity(0.06),
                  ),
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

                              Expanded(
                                child: Text(
                                  announcement.clubName,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isLight ? t.primaryText : Colors.white,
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
                                  color: isLight
                                      ? t.secondaryText
                                      : Colors.white.withOpacity(0.35)),
                            ),
                            RoleGate(
                              clubId: announcement.clubId,
                              requiredRole: AccessRole.member,
                              child: IconButton(
                                onPressed: () =>
                                    _openAnnouncementForm(announcement),
                                icon: Icon(
                                  Icons.edit_outlined,
                                  color: isLight ? t.primaryText : Colors.white,
                                  size: 18,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              isExpanded
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              color: isLight
                                  ? t.secondaryText
                                  : Colors.white.withOpacity(0.4),
                              size: 16,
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
                        color: isLight
                            ? t.secondaryText
                            : Colors.white.withOpacity(0.6),
                        height: 1.5,
                      ),
                      maxLines: isExpanded ? null : 3,
                      overflow: isExpanded ? null : TextOverflow.ellipsis,
                    ),
                    if (isExpanded) ...[
                      const SizedBox(height: 12),
                      Divider(
                        color: isLight ? t.border : Colors.white.withOpacity(0.08),
                        height: 1,
                      ),
                      const SizedBox(height: 12),
                      // Text(
                      //   announcement.visibleUntil == null
                      //       ? 'Home feed visibility: no end date'
                      //       : 'Home feed visibility: ${formatExpiryHint(announcement.visibleUntil)}',
                      //   style: TextStyle(
                      //     color: isLight ? t.secondaryText : Colors.white.withOpacity(0.5),
                      //     fontSize: 12,
                      //   ),
                      // ),
                      // if (announcement.visibleUntil != null) ...[
                      //   const SizedBox(height: 6),
                      //   Text(
                      //     'Ends on ${formatLongDate(announcement.visibleUntil!)} at ${formatTime(announcement.visibleUntil!)}',
                      //     style: TextStyle(
                      //       color: isLight ? t.secondaryText.withOpacity(0.7) : Colors.white.withOpacity(0.4),
                      //       fontSize: 12,
                      //     ),
                      //   ),
                      // ],
                      if (announcement.link.trim().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _buildAnnouncementAction(
                          label: 'Open link',
                          value: announcement.link,
                          icon: Icons.link_outlined,
                          onTap: () => _openExternalLink(announcement.link),
                        ),
                      ],
                      if (announcement.scanner.trim().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _buildAnnouncementAction(
                          label: 'Open scanner',
                          value: announcement.scanner,
                          icon: Icons.qr_code_scanner_outlined,
                          onTap: () => _openExternalLink(announcement.scanner),
                        ),
                      ],
                    ],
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
                            color: isLight
                                ? t.inputBackground
                                : announcement.tagColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isLight
                                  ? t.border
                                  : announcement.tagColor.withOpacity(0.3),
                            ),
                          ),
                          child: Text(
                            announcement.tag,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isLight
                                  ? t.primaryText
                                  : announcement.tagColor.withOpacity(0.9),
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
                              color: const Color(0xFFFDF3D7),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isLight ? t.accent : const Color(0xFFD4A017).withOpacity(0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.lock_outline,
                                  size: 11,
                                  color: const Color(0xFF8A6910),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Members only',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF8A6910),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (announcement.visibleUntil != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: announcement.isExpiringSoon
                                  ? const Color(0xFFFEE2E2)
                                  : (isLight
                                      ? t.inputBackground
                                      : Colors.white.withOpacity(0.06)),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: announcement.isExpiringSoon
                                    ? const Color(0xFFFCA5A5)
                                    : (isLight
                                        ? t.border
                                        : Colors.white.withOpacity(0.08)),
                              ),
                            ),
                            child: Text(
                              formatExpiryHint(announcement.visibleUntil),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: announcement.isExpiringSoon
                                    ? const Color(0xFF991B1B)
                                    : (isLight
                                        ? t.secondaryText
                                        : Colors.white.withOpacity(0.72)),
                              ),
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
                // Feed expiry is shown on the notice card tag; omit here in detail dialog.
                // const SizedBox(height: 14),
                // Text(
                //   announcement.visibleUntil == null
                //       ? 'Home feed visibility: no end date'
                //       : 'Home feed visibility: ${formatExpiryHint(announcement.visibleUntil)}',
                //   style: TextStyle(
                //     color: Colors.white.withOpacity(0.5),
                //     fontSize: 12,
                //   ),
                // ),
                // if (announcement.visibleUntil != null) ...[
                //   const SizedBox(height: 6),
                //   Text(
                //     'Ends on ${formatLongDate(announcement.visibleUntil!)} at ${formatTime(announcement.visibleUntil!)}',
                //     style: TextStyle(
                //       color: Colors.white.withOpacity(0.45),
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
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isLight ? t.subtle : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isLight ? t.border : Colors.white.withOpacity(0.08),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isLight ? t.accent : const Color(0xFFD4A017),
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: isLight ? t.primaryText : Colors.white.withOpacity(0.95),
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
                      color: isLight ? t.secondaryText : Colors.white.withOpacity(0.55),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: isLight ? t.secondaryText : Colors.white.withOpacity(0.4),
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
    List<_EmptyStateAction> actions = const <_EmptyStateAction>[],
  }) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: isLight ? t.surface : const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isLight ? t.border : Colors.white.withOpacity(0.07)),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: isLight ? t.accent : const Color(0xFFD4A017),
            size: 30,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: isLight ? t.primaryText : Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: isLight ? t.secondaryText : Colors.white.withOpacity(0.4),
              height: 1.5,
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: actions.map(_buildEmptyStateActionButton).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNoticeSearchField() {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return TextField(
      controller: _noticeSearchController,
      onChanged: (value) {
        setState(() => _noticeSearchQuery = value);
      },
      style: TextStyle(color: isLight ? t.primaryText : Colors.white),
      decoration: InputDecoration(
        hintText: 'Search by club, tag, or message',
        hintStyle: TextStyle(
          color: isLight ? t.secondaryText : Colors.white.withOpacity(0.35),
        ),
        prefixIcon: Icon(
          Icons.search,
          color: isLight ? t.secondaryText : const Color(0xFFD4A017),
        ),
        suffixIcon: _noticeSearchQuery.trim().isEmpty
            ? null
            : IconButton(
                onPressed: () {
                  _noticeSearchController.clear();
                  setState(() => _noticeSearchQuery = '');
                },
                icon: Icon(
                  Icons.close,
                  color: isLight ? t.secondaryText : Colors.white70,
                ),
              ),
        filled: true,
        fillColor: isLight ? t.inputBackground : const Color(0xFF1A1A1A),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: isLight ? t.border : Colors.white.withOpacity(0.06)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: isLight ? t.accent : const Color(0xFFD4A017)),
        ),
      ),
    );
  }

  Widget _buildNoticeControls() {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _buildNoticeChip(
                label: 'All',
                isSelected: _selectedNoticeFilter == _NoticeFilter.all,
                onTap: () => setState(() {
                  _selectedNoticeFilter = _NoticeFilter.all;
                }),
              ),
              _buildNoticeChip(
                label: 'My clubs',
                isSelected: _selectedNoticeFilter == _NoticeFilter.myClubs,
                onTap: () => setState(() {
                  _selectedNoticeFilter = _NoticeFilter.myClubs;
                }),
              ),
              _buildNoticeChip(
                label: 'Members only',
                isSelected: _selectedNoticeFilter == _NoticeFilter.membersOnly,
                onTap: () => setState(() {
                  _selectedNoticeFilter = _NoticeFilter.membersOnly;
                }),
              ),
              _buildNoticeChip(
                label: 'Expiring soon',
                isSelected: _selectedNoticeFilter == _NoticeFilter.expiringSoon,
                onTap: () => setState(() {
                  _selectedNoticeFilter = _NoticeFilter.expiringSoon;
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: isLight ? t.surface : const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isLight ? t.border : Colors.white.withOpacity(0.06)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<_NoticeSort>(
              value: _selectedNoticeSort,
              dropdownColor: isLight ? t.surface : const Color(0xFF1A1A1A),
              iconEnabledColor: isLight ? t.accent : const Color(0xFFD4A017),
              style: TextStyle(color: isLight ? t.primaryText : Colors.white),
              items: const [
                DropdownMenuItem(
                  value: _NoticeSort.newest,
                  child: Text('Sort: Newest'),
                ),
                DropdownMenuItem(
                  value: _NoticeSort.oldest,
                  child: Text('Sort: Oldest'),
                ),
                DropdownMenuItem(
                  value: _NoticeSort.expiringSoon,
                  child: Text('Sort: Expiring soon'),
                ),
              ],
              onChanged: (value) {
                if (value == null) {
                  return;
                }
                setState(() => _selectedNoticeSort = value);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoticeChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onTap(),
        backgroundColor: isLight ? t.inputBackground : const Color(0xFF1A1A1A),
        selectedColor: isLight ? t.accent : const Color(0xFFD4A017).withOpacity(0.16),
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected
              ? Colors.white
              : (isLight ? t.primaryText : Colors.white.withOpacity(0.72)),
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        side: BorderSide(
          color: isSelected
              ? (isLight ? t.accent : const Color(0xFFD4A017).withOpacity(0.35))
              : (isLight ? t.border : Colors.white.withOpacity(0.06)),
        ),
      ),
    );
  }

  List<Announcement> _applyNoticeFilters({
    required List<Announcement> announcements,
    required UserMembershipProvider memberships,
  }) {
    final query = _noticeSearchQuery.trim().toLowerCase();
    final filtered = announcements.where((announcement) {
      final matchesQuery =
          query.isEmpty ||
          announcement.clubName.toLowerCase().contains(query) ||
          announcement.tag.toLowerCase().contains(query) ||
          announcement.message.toLowerCase().contains(query);
      if (!matchesQuery) {
        return false;
      }

      return switch (_selectedNoticeFilter) {
        _NoticeFilter.all => true,
        _NoticeFilter.myClubs => memberships.roleByClubId.containsKey(
          announcement.clubId.trim(),
        ),
        _NoticeFilter.membersOnly => announcement.isClubMembersOnly,
        _NoticeFilter.expiringSoon => announcement.isExpiringSoon,
      };
    }).toList();

    filtered.sort((left, right) {
      return switch (_selectedNoticeSort) {
        _NoticeSort.newest => right.createdAt.compareTo(left.createdAt),
        _NoticeSort.oldest => left.createdAt.compareTo(right.createdAt),
        _NoticeSort.expiringSoon => _compareAnnouncementsByExpiry(left, right),
      };
    });

    return filtered;
  }

  int _compareAnnouncementsByExpiry(Announcement left, Announcement right) {
    final leftUntil = left.visibleUntil;
    final rightUntil = right.visibleUntil;
    if (leftUntil == null && rightUntil == null) {
      return right.createdAt.compareTo(left.createdAt);
    }
    if (leftUntil == null) {
      return 1;
    }
    if (rightUntil == null) {
      return -1;
    }
    final expiryComparison = leftUntil.compareTo(rightUntil);
    if (expiryComparison != 0) {
      return expiryComparison;
    }
    return right.createdAt.compareTo(left.createdAt);
  }

  Widget _buildEmptyStateActionButton(_EmptyStateAction action) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    if (action.isPrimary) {
      return ElevatedButton(
        onPressed: action.onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: isLight ? t.accent : const Color(0xFFD4A017),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
        child: Text(action.label),
      );
    }

    return OutlinedButton(
      onPressed: action.onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: isLight ? t.primaryText : Colors.white,
        side: BorderSide(
          color: isLight ? t.border : Colors.white.withOpacity(0.12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      ),
      child: Text(action.label),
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

class _EmptyStateAction {
  const _EmptyStateAction({
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isPrimary;
}
