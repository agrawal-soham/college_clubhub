import 'package:flutter/material.dart';

import '../models/club_model.dart';
import '../models/event_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'club_detail_screen.dart';
import 'club_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  final List<String> _categories = <String>[
    'All',
    'Technical',
    'Cultural',
    'Sports',
    'Student Welfare',
  ];

  int _selectedIndex = 0;
  int _selectedCategory = 0;

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    if (user == null) {
      return const SizedBox.shrink();
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        backgroundColor: const Color(0xFF111111),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFFD4A017),
        unselectedItemColor: const Color(0xFF555555),
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.groups), label: 'Clubs'),
          BottomNavigationBarItem(icon: Icon(Icons.event), label: 'Events'),
          BottomNavigationBarItem(icon: Icon(Icons.campaign), label: 'Notices'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: _firestoreService.revision,
        builder: (context, revision, child) {
          switch (_selectedIndex) {
            case 1:
              return const ClubScreen();
            case 2:
              return _EventsTab(
                firestoreService: _firestoreService,
                categories: _categories,
                selectedCategory: _categories[_selectedCategory],
                onCategorySelected: (index) {
                  setState(() => _selectedCategory = index);
                },
              );
            case 3:
              return _NoticesTab(firestoreService: _firestoreService);
            case 4:
              return _ProfileTab(
                user: user,
                authService: _authService,
                firestoreService: _firestoreService,
              );
            case 0:
            default:
              return _DashboardTab(
                user: user,
                firestoreService: _firestoreService,
                selectedCategory: _categories[_selectedCategory],
                onCategorySelected: (index) {
                  setState(() => _selectedCategory = index);
                },
                categories: _categories,
                openClubs: () {
                  setState(() => _selectedIndex = 1);
                },
              );
          }
        },
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  const _DashboardTab({
    required this.user,
    required this.firestoreService,
    required this.selectedCategory,
    required this.onCategorySelected,
    required this.categories,
    required this.openClubs,
  });

  final UserModel user;
  final FirestoreService firestoreService;
  final String selectedCategory;
  final ValueChanged<int> onCategorySelected;
  final List<String> categories;
  final VoidCallback openClubs;

  Future<_DashboardData> _loadData() async {
    final clubs = await firestoreService.getUserClubs(user.uid);
    final events = await firestoreService.getEventsByCategory(selectedCategory);
    final notices = await firestoreService.getAnnouncements();
    return _DashboardData(clubs: clubs, events: events, notices: notices);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<_DashboardData>(
        future: _loadData(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFD4A017)),
            );
          }

          final data = snapshot.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _Header(user: user),
                const SizedBox(height: 16),
                const _SearchCard(
                  message:
                      'Stay on top of club activity, notices, and upcoming events.',
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _MetricCard(
                        title: 'Joined Clubs',
                        value: '${data.clubs.length}',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        title: 'Upcoming',
                        value: '${data.events.length}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _SectionTitle(
                  title: 'My Clubs',
                  actionLabel: 'Explore All',
                  onTap: openClubs,
                ),
                const SizedBox(height: 12),
                if (data.clubs.isEmpty)
                  const _EmptyPanel(
                    title: 'No clubs joined yet.',
                    subtitle: 'Use the Clubs tab to explore societies.',
                  )
                else
                  SizedBox(
                    height: 124,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: data.clubs.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final club = data.clubs[index];
                        return _ClubCard(club: club);
                      },
                    ),
                  ),
                const SizedBox(height: 24),
                const _SectionTitle(title: 'Event Categories'),
                const SizedBox(height: 12),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final active = categories[index] == selectedCategory;
                      return GestureDetector(
                        onTap: () => onCategorySelected(index),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0xFFD4A017)
                                : const Color(0xFF1F1F1F),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Text(
                            categories[index],
                            style: TextStyle(
                              color: active ? Colors.black : Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),
                const _SectionTitle(title: 'Upcoming Events'),
                const SizedBox(height: 12),
                if (data.events.isEmpty)
                  const _EmptyPanel(
                    title: 'No events available.',
                    subtitle: 'Try switching the category filter.',
                  )
                else
                  ...data.events.map((event) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _EventTile(event: event),
                      )),
                const SizedBox(height: 24),
                const _SectionTitle(title: 'Announcements'),
                const SizedBox(height: 12),
                ...data.notices.take(2).map((notice) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _NoticeTile(notice: notice),
                    )),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EventsTab extends StatelessWidget {
  const _EventsTab({
    required this.firestoreService,
    required this.categories,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  final FirestoreService firestoreService;
  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<int> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<List<Event>>(
        future: firestoreService.getEventsByCategory(selectedCategory),
        builder: (context, snapshot) {
          final events = snapshot.data ?? <Event>[];
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const _SectionTitle(title: 'Events'),
                const SizedBox(height: 12),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final active = categories[index] == selectedCategory;
                      return GestureDetector(
                        onTap: () => onCategorySelected(index),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0xFFD4A017)
                                : const Color(0xFF1F1F1F),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Text(
                            categories[index],
                            style: TextStyle(
                              color: active ? Colors.black : Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.separated(
                    itemCount: events.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      return _EventTile(event: events[index]);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NoticesTab extends StatelessWidget {
  const _NoticesTab({required this.firestoreService});

  final FirestoreService firestoreService;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: firestoreService.getAnnouncements(),
        builder: (context, snapshot) {
          final notices = snapshot.data ?? <Map<String, dynamic>>[];
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            itemCount: notices.length + 1,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              if (index == 0) {
                return const _SectionTitle(title: 'Notices');
              }
              return _NoticeTile(notice: notices[index - 1]);
            },
          );
        },
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({
    required this.user,
    required this.authService,
    required this.firestoreService,
  });

  final UserModel user;
  final AuthService authService;
  final FirestoreService firestoreService;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<List<Club>>(
        future: firestoreService.getUserClubs(user.uid),
        builder: (context, snapshot) {
          final clubs = snapshot.data ?? <Club>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: <Widget>[
              const _SectionTitle(title: 'Profile'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F1F1F),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: const Color(0xFFD4A017),
                      child: Text(
                        user.initials,
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            user.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            user.email,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ...clubs.map((club) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ClubListTile(club: club),
                  )),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: authService.signOut,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFD4A017),
                  side: const BorderSide(color: Color(0xFFD4A017)),
                ),
                child: const Text('Sign Out'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DashboardData {
  const _DashboardData({
    required this.clubs,
    required this.events,
    required this.notices,
  });

  final List<Club> clubs;
  final List<Event> events;
  final List<Map<String, dynamic>> notices;
}

class _Header extends StatelessWidget {
  const _Header({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning'
        : hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              greeting,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              user.name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFFD4A017),
              ),
            ),
          ],
        ),
        CircleAvatar(
          radius: 21,
          backgroundColor: const Color(0xFFD4A017),
          child: Text(
            user.initials,
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchCard extends StatelessWidget {
  const _SearchCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.search, color: Color(0xFFD4A017)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
  });

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.actionLabel,
    this.onTap,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (actionLabel != null)
          GestureDetector(
            onTap: onTap,
            child: Text(
              actionLabel!,
              style: const TextStyle(
                color: Color(0xFFD4A017),
                fontSize: 11,
                letterSpacing: 0.8,
              ),
            ),
          ),
      ],
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: <Widget>[
          const Icon(Icons.info_outline, color: Color(0xFFD4A017), size: 28),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClubCard extends StatelessWidget {
  const _ClubCard({required this.club});

  final Club club;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (routeContext) => ClubDetailScreen(clubId: club.id),
          ),
        );
      },
      child: Container(
        width: 170,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: _gradient(club.category)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(club.emoji, style: const TextStyle(fontSize: 26)),
            const Spacer(),
            Text(
              club.name,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              club.role,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final time =
        '${event.date.day}/${event.date.month} - ${event.date.hour.toString().padLeft(2, '0')}:${event.date.minute.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: _gradient(event.category)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(event.emoji, style: const TextStyle(fontSize: 22)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  event.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${event.clubName} - $time',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event.venue,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoticeTile extends StatelessWidget {
  const _NoticeTile({required this.notice});

  final Map<String, dynamic> notice;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '${notice['emoji']} ${notice['club']}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            notice['message'] as String,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClubListTile extends StatelessWidget {
  const _ClubListTile({required this.club});

  final Club club;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Text(club.emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              club.name,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            club.role,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

List<Color> _gradient(String category) {
  switch (category) {
    case 'Technical':
      return const <Color>[Color(0xFF050A1A), Color(0xFF1A2A6B)];
    case 'Cultural':
      return const <Color>[Color(0xFF1A0505), Color(0xFF6B0F0F)];
    case 'Sports':
      return const <Color>[Color(0xFF071A05), Color(0xFF2C6B1A)];
    case 'Student Welfare':
      return const <Color>[Color(0xFF1A1205), Color(0xFF6B3D0D)];
    default:
      return const <Color>[Color(0xFF232323), Color(0xFF373737)];
  }
}
