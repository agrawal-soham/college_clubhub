import 'package:flutter/material.dart';
import 'club_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Track selected bottom nav tab
  int _selectedIndex = 0;
  // Events data
  final List<Map<String, dynamic>> _events = [
    {
      'id': 'hacksagon',
      'title': 'Hacksagon',
      'club': 'IEEE',
      'clubId': 'ieee',
      'clubName': 'IEEE',
      'type': '36Hr Coding Competition',
      'emoji': '💻',
      'date': 'Mar 15',
      'time': '9:00 AM',
      'venue': 'CS Lab Block',
      'gradient': [Color(0xFF050a1a), Color(0xFF1a2a6B)],
    },
    {
      'id': 'striyochit',
      'title': 'Striyochit',
      'club': 'Rotaract',
      'clubId': 'rotaract',
      'clubName': 'Rotaract',
      'type': 'Women\'s Day Event',
      'emoji': '🌸',
      'date': 'Mar 8',
      'time': '10:00 AM',
      'venue': 'College Auditorium',
      'gradient': [Color(0xFF1a051a), Color(0xFF6B0F6B)],
    },
  ];
  // ── Track selected category chip ──
  int _selectedCategory = 0;

  // ── Simulate whether user has joined clubs ──
  // true  = show clubs grid
  // false = show empty state
  // Later this will come from Firebase
  bool _hasJoinedClubs = true;

  // ── Category chips data ──
  final List<Map<String, String>> _categories = [
    {'icon': '🌐', 'label': 'All'},
    {'icon': '💻', 'label': 'Technical'},
    {'icon': '🎭', 'label': 'Cultural'},
    {'icon': '⚽', 'label': 'Sports'},
    {'icon': '🤝', 'label': 'Student Welfare'},
  ];

  // ── Clubs data ──
  final List<Map<String, dynamic>> _clubs = [
    {
      'name': 'IEEE',
      'emoji': '⚡',
      'category': 'Technical',
      'members': 85,
      'role': 'Member',
      'gradient': [Color(0xFF050a1a), Color(0xFF1a2a6B)],
    },
    // {
    //   'name': 'ASAF',
    //   'emoji': '🚀',
    //   'category': 'Technical',
    //   'members': 60,
    //   'role': 'Member',
    //   'gradient': [Color(0xFF0a0518), Color(0xFF1a0d3d)],
    // },
    {
      'name': 'E-Cell',
      'emoji': '💡',
      'category': 'Technical',
      'members': 72,
      'role': 'Member',
      'gradient': [Color(0xFF1a1a05), Color(0xFF3d3d0d)],
    },
    {
      'name': 'Manchatantra',
      'emoji': '🎭',
      'category': 'Cultural',
      'members': 48,
      'role': 'Executive',
      'gradient': [Color(0xFF1a0505), Color(0xFF6B0F0F)],
    },
    // {
    //   'name': 'Beathoppers',
    //   'emoji': '🎵',
    //   'category': 'Cultural',
    //   'members': 55,
    //   'role': 'Member',
    //   'gradient': [Color(0xFF0a0a05), Color(0xFF3d3d1a)],
    // },
    // {
    //   'name': 'Rotaract',
    //   'emoji': '🤝',
    //   'category': 'Student Welfare',
    //   'members': 90,
    //   'role': 'Member',
    //   'gradient': [Color(0xFF051a05), Color(0xFF1a6B1a)],
    // },
    {
      'name': 'SGM',
      'emoji': '🌟',
      'category': 'Student Welfare',
      'members': 65,
      'role': 'Member',
      'gradient': [Color(0xFF1a0d05), Color(0xFF6B3d0d)],
    },
  ];
  // Announcements data
  final List<Map<String, dynamic>> _announcements = [
    {
      'club': 'Manchatantra',
      'emoji': '🎭',
      'message':
          'Rehearsals for the upcoming play start this Monday at 5PM in the Auditorium. All members must attend!',
      'time': '2 hours ago',
      'tag': 'Important',
      'tagColor': Color(0xFFC0392B),
    },
    {
      'club': 'IEEE',
      'emoji': '⚡',
      'message':
          'Hacksagon registrations are now open! Register before March 10th. Limited seats available.',
      'time': '5 hours ago',
      'tag': 'Event',
      'tagColor': Color(0xFF1a2a6B),
    },
    {
      'club': 'E-Cell',
      'emoji': '💡',
      'message':
          'Guest lecture on Startup Funding this Friday at 3PM. Open for all students!',
      'time': 'Yesterday',
      'tag': 'Lecture',
      'tagColor': Color(0xFF3d3d0d),
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),

      // ── BOTTOM NAVIGATION BAR ──
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(0.07), width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            setState(() => _selectedIndex = index);
          },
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

      // ── END BOTTOM NAVIGATION BAR ──
      body: _selectedIndex == 1
          ? const ClubScreen()
          : SafeArea(
              child: Column(
                children: [
                  // ── HEADER ──
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Left — Greeting + Name
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Good Morning 🌅',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withOpacity(0.5),
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              '<NAME>',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFD4A017),
                              ),
                            ),
                          ],
                        ),

                        // Right — Bell + Avatar
                        Row(
                          children: [
                            // Notification Bell
                            Stack(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1F1F1F),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.08),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.notifications_outlined,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),

                                // Red dot
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFC0392B),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(width: 10),

                            // Avatar
                            Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFD4A017),
                                    Color(0xFF8B1A1A),
                                  ],
                                ),
                              ),
                              child: const Padding(
                                padding: EdgeInsets.all(2),
                                child: CircleAvatar(
                                  backgroundColor: Color(0xFF1F1F1F),
                                  child: Text(
                                    'A',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // ── END HEADER ──

                  // ── SEARCH BAR ──
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 4,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F1F1F),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.07),
                        ),
                      ),
                      child: Row(
                        children: [
                          // Search Icon
                          Padding(
                            padding: const EdgeInsets.only(left: 16),
                            child: Icon(
                              Icons.search,
                              color: Colors.white.withOpacity(0.4),
                              size: 20,
                            ),
                          ),

                          // Search Text Field
                          const Expanded(
                            child: TextField(
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Search clubs, events, members...',
                                hintStyle: TextStyle(
                                  color: Color(0xFF777777),
                                  fontSize: 13,
                                ),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),

                          // Filter Button
                          GestureDetector(
                            onTap: () {},
                            child: Container(
                              margin: const EdgeInsets.only(right: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFFD4A017,
                                ).withOpacity(0.12),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(
                                    0xFFD4A017,
                                  ).withOpacity(0.25),
                                ),
                              ),
                              child: const Text(
                                'Filter',
                                style: TextStyle(
                                  color: Color(0xFFD4A017),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // ── END SEARCH BAR ──

                  // ── CATEGORY CHIPS ──
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final isActive = _selectedCategory == index;
                        return GestureDetector(
                          onTap: () {
                            setState(() => _selectedCategory = index);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              gradient: isActive
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFF8B1A1A),
                                        Color(0xFFC0392B),
                                      ],
                                    )
                                  : null,
                              color: isActive ? null : const Color(0xFF1F1F1F),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isActive
                                    ? Colors.transparent
                                    : Colors.white.withOpacity(0.08),
                              ),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  _categories[index]['icon']!,
                                  style: const TextStyle(fontSize: 13),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _categories[index]['label']!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: isActive
                                        ? Colors.white
                                        : const Color(0xFF777777),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  // ── END CATEGORY CHIPS ──

                  // ── MY CLUBS ──
                  const SizedBox(height: 22),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Section Title
                        const Text(
                          'My Clubs',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),

                        // Explore All
                        GestureDetector(
                          onTap: () {},
                          child: const Text(
                            'Explore All',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFFD4A017),
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Clubs Grid OR Empty State
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _hasJoinedClubs
                                // ── CLUBS GRID ──
                                ? GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 2,
                                          crossAxisSpacing: 12,
                                          mainAxisSpacing: 12,
                                          childAspectRatio: 1.4,
                                        ),
                                    itemCount: _clubs.length,
                                    itemBuilder: (context, index) {
                                      // Club card
                                      final club = _clubs[index];
                                      final isExec =
                                          club['role'] == 'Executive';

                                      return GestureDetector(
                                        onTap: () {},
                                        child: Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: List<Color>.from(
                                                club['gradient'],
                                              ),
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              18,
                                            ),
                                            border: Border.all(
                                              color: Colors.white.withOpacity(
                                                0.07,
                                              ),
                                            ),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(14),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                // Top row — role badge + emoji
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    // Role badge
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 8,
                                                            vertical: 3,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: isExec
                                                            ? const Color(
                                                                0xFFD4A017,
                                                              ).withOpacity(0.2)
                                                            : Colors.white
                                                                  .withOpacity(
                                                                    0.08,
                                                                  ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              10,
                                                            ),
                                                        border: Border.all(
                                                          color: isExec
                                                              ? const Color(
                                                                  0xFFD4A017,
                                                                ).withOpacity(
                                                                  0.3,
                                                                )
                                                              : Colors.white
                                                                    .withOpacity(
                                                                      0.1,
                                                                    ),
                                                        ),
                                                      ),
                                                      child: Text(
                                                        club['role'],
                                                        style: TextStyle(
                                                          fontSize: 9,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: isExec
                                                              ? const Color(
                                                                  0xFFD4A017,
                                                                )
                                                              : Colors.white
                                                                    .withOpacity(
                                                                      0.5,
                                                                    ),
                                                          letterSpacing: 0.5,
                                                        ),
                                                      ),
                                                    ),

                                                    // Emoji
                                                    Text(
                                                      club['emoji'],
                                                      style: const TextStyle(
                                                        fontSize: 26,
                                                      ),
                                                    ),
                                                  ],
                                                ),

                                                const Spacer(),

                                                // Club name
                                                Text(
                                                  club['name'],
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.white,
                                                  ),
                                                ),

                                                const SizedBox(height: 3),

                                                // Member count
                                                Text(
                                                  '${club['members']} members',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    color: Colors.white
                                                        .withOpacity(0.4),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  )
                                // ── EMPTY STATE ──
                                : Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 40,
                                      horizontal: 20,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1F1F1F),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.07),
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        // Icon
                                        Container(
                                          width: 70,
                                          height: 70,
                                          decoration: BoxDecoration(
                                            color: const Color(
                                              0xFFD4A017,
                                            ).withOpacity(0.1),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: const Color(
                                                0xFFD4A017,
                                              ).withOpacity(0.2),
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.group_outlined,
                                            color: Color(0xFFD4A017),
                                            size: 32,
                                          ),
                                        ),

                                        const SizedBox(height: 16),

                                        // Title
                                        const Text(
                                          'You haven\'t joined any clubs yet!',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),

                                        const SizedBox(height: 8),

                                        // Subtitle
                                        Text(
                                          'Explore and join clubs to see\nthem appear here',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.white.withOpacity(
                                              0.4,
                                            ),
                                            height: 1.5,
                                          ),
                                        ),

                                        const SizedBox(height: 20),

                                        // Explore Button
                                        GestureDetector(
                                          onTap: () {},
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 24,
                                              vertical: 12,
                                            ),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [
                                                  Color(0xFF8B1A1A),
                                                  Color(0xFFC0392B),
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(25),
                                            ),
                                            child: const Text(
                                              'Explore Clubs',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                            // ── UPCOMING EVENTS ──
                            const SizedBox(height: 28),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Upcoming Events',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {},
                                  child: const Text(
                                    'View All',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFFD4A017),
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            SizedBox(
                              height: 180,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _events.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 14),
                                itemBuilder: (context, index) {
                                  final event = _events[index];
                                  return GestureDetector(
                                    onTap: () {},
                                    child: Container(
                                      width: 200,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: Colors.white.withOpacity(0.07),
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // Top colored section
                                          Container(
                                            height: 90,
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                                colors: List<Color>.from(
                                                  event['gradient'],
                                                ),
                                              ),
                                            ),
                                            child: Stack(
                                              children: [
                                                // Faded emoji background
                                                Positioned(
                                                  right: -10,
                                                  bottom: -10,
                                                  child: Text(
                                                    event['emoji'],
                                                    style: TextStyle(
                                                      fontSize: 70,
                                                      color: Colors.white
                                                          .withOpacity(0.15),
                                                    ),
                                                  ),
                                                ),

                                                // Date badge
                                                Positioned(
                                                  top: 10,
                                                  right: 10,
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 4,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black
                                                          .withOpacity(0.4),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      event['date'],
                                                      style: const TextStyle(
                                                        fontSize: 10,
                                                        color: Color(
                                                          0xFFD4A017,
                                                        ),
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                ),

                                                // Emoji center
                                                Center(
                                                  child: Text(
                                                    event['emoji'],
                                                    style: const TextStyle(
                                                      fontSize: 36,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),

                                          // Bottom info section
                                          Container(
                                            color: const Color(0xFF1F1F1F),
                                            padding: const EdgeInsets.all(10),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                // Club name
                                                Text(
                                                  event['club'],
                                                  style: const TextStyle(
                                                    fontSize: 9,
                                                    color: Color(0xFFD4A017),
                                                    letterSpacing: 1.5,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),

                                                const SizedBox(height: 3),

                                                // Event title
                                                Text(
                                                  event['title'],
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.white,
                                                  ),
                                                ),

                                                const SizedBox(height: 5),

                                                // Time + venue
                                                Row(
                                                  children: [
                                                    Icon(
                                                      Icons.access_time,
                                                      size: 10,
                                                      color: Colors.white
                                                          .withOpacity(0.4),
                                                    ),
                                                    const SizedBox(width: 3),
                                                    Expanded(
                                                      child: Text(
                                                        '${event['time']} · ${event['venue']}',
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          color: Colors.white
                                                              .withOpacity(0.4),
                                                        ),
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),

                            // ── END UPCOMING EVENTS ──
                            // ── ANNOUNCEMENTS ──
                            const SizedBox(height: 28),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Announcements',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {},
                                  child: const Text(
                                    'View All',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFFD4A017),
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _announcements.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final a = _announcements[index];
                                return Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1F1F1F),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.06),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Top row — club name + time
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          // Club emoji + name
                                          Row(
                                            children: [
                                              Text(
                                                a['emoji'],
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                a['club'],
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ],
                                          ),

                                          // Time
                                          Text(
                                            a['time'],
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.white.withOpacity(
                                                0.35,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),

                                      const SizedBox(height: 8),

                                      // Message
                                      Text(
                                        a['message'],
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.white.withOpacity(0.6),
                                          height: 1.5,
                                        ),
                                      ),

                                      const SizedBox(height: 10),

                                      // Tag badge
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: (a['tagColor'] as Color)
                                              .withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: (a['tagColor'] as Color)
                                                .withOpacity(0.3),
                                          ),
                                        ),
                                        child: Text(
                                          a['tag'],
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: (a['tagColor'] as Color)
                                                .withOpacity(0.9),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),

                            // ── END ANNOUNCEMENTS ──
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // ── END MY CLUBS ──
                ],
              ),
            ),
    );
  }
}
