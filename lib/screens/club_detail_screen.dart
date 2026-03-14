// import 'package:flutter/material.dart';

// class ClubDetailScreen extends StatelessWidget {
//   const ClubDetailScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Club Details"),
//       ),
//       body: const Center(
//         child: Text("Club Detail Screen"),
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';

class ClubDetailScreen extends StatefulWidget {
  final Map<String, dynamic> club;

  const ClubDetailScreen({super.key, required this.club});

  @override
  State<ClubDetailScreen> createState() => _ClubDetailScreenState();
}

class _ClubDetailScreenState extends State<ClubDetailScreen>
    with SingleTickerProviderStateMixin {
  int _selectedTab = 0;
  late ScrollController _scrollController;
  bool _heroCollapsed = false;

  final List<String> _tabs = ['About', 'Members', 'Upcoming', 'Past Events'];

  // ── Extra club-specific data ──
  final Map<String, Map<String, dynamic>> _clubExtras = {
    // ── IEEE ──
    'IEEE': {
      'tagline': 'INNOVATE. CONNECT. LEAD.',
      'bannerColor': [Color(0xFF050a1a), Color(0xFF0d1f5c), Color(0xFF1a2a6B)],
      'stats': {'Members': 14, 'Projects': 8, 'Awards': 3},
      'statIcons': {'Members': '👥', 'Projects': '💻', 'Awards': '🏆'},
      'about':
          'IEEE IIITM is a student chapter of the world\'s largest technical professional organization. We foster innovation, technical skills, and professional development through workshops, hackathons, and research projects.',
      'founded': 'Est. 2010',
      'faculty': 'Dr. Rajesh Kumar',
      'location': 'CS Lab Block',
      'members': [
        {
          'name': 'Arjun Sharma',
          'role': 'President',
          'avatar': '👨‍💻',
          'branch': 'CSE 3rd Year',
        },
        {
          'name': 'Priya Patel',
          'role': 'Vice President',
          'avatar': '👩‍💻',
          'branch': 'ECE 3rd Year',
        },
        {
          'name': 'Rahul Verma',
          'role': 'Technical Head',
          'avatar': '👨‍🔬',
          'branch': 'CSE 2nd Year',
        },
        {
          'name': 'Sneha Gupta',
          'role': 'Member',
          'avatar': '👩‍🎓',
          'branch': 'IT 2nd Year',
        },
        {
          'name': 'Karan Singh',
          'role': 'Member',
          'avatar': '👨‍🎓',
          'branch': 'CSE 1st Year',
        },
      ],
      'upcoming': [
        {
          'title': 'Hacksagon 2025',
          'date': 'Mar 15',
          'time': '9:00 AM',
          'location': 'CS Lab Block',
          'tag': 'Hackathon',
          'color': Color(0xFF1a2a6B),
        },
        {
          'title': 'PCB Design Workshop',
          'date': 'Mar 22',
          'time': '2:00 PM',
          'location': 'ECE Lab',
          'tag': 'Workshop',
          'color': Color(0xFF0d3d2a),
        },
      ],
      'pastEvents': [
        {
          'title': 'CodeSprint 2024',
          'date': 'Jan 10, 2024',
          'description': 'Annual coding competition with 120+ participants.',
          'tag': 'Competition',
        },
        {
          'title': 'AI/ML Bootcamp',
          'date': 'Nov 5, 2023',
          'description': '3-day intensive bootcamp on machine learning basics.',
          'tag': 'Workshop',
        },
      ],
    },

    // ── Manchatantra ──
    'Manchatantra': {
      'tagline': 'THE ART OF EXPRESSION',
      'bannerColor': [Color(0xFF1a0505), Color(0xFF4a0a0a), Color(0xFF6B0F0F)],
      'stats': {'Members': 48, 'Productions': 12, 'Awards': 6},
      'statIcons': {'Members': '👥', 'Productions': '🎭', 'Awards': '🏆'},
      'about':
          'Manchatantra is the premier acting club of our college, dedicated to the art of theatre, street plays, and dramatic expression. We believe every story deserves to be told — with passion, power, and purpose.',
      'founded': 'Est. 2015',
      'faculty': 'Dr. Priya Sharma',
      'location': 'Auditorium Block',
      'members': [
        {
          'name': 'Aisha Khan',
          'role': 'Director',
          'avatar': '👩‍🎭',
          'branch': 'CSE 4th Year',
        },
        {
          'name': 'Vikram Nair',
          'role': 'Lead Actor',
          'avatar': '🎭',
          'branch': 'MBA 2nd Year',
        },
        {
          'name': 'Riya Desai',
          'role': 'Choreographer',
          'avatar': '💃',
          'branch': 'ECE 3rd Year',
        },
        {
          'name': 'Dev Malhotra',
          'role': 'Stage Manager',
          'avatar': '🎬',
          'branch': 'IT 2nd Year',
        },
        {
          'name': 'Tanya Bose',
          'role': 'Member',
          'avatar': '👩‍🎓',
          'branch': 'CSE 1st Year',
        },
      ],
      'upcoming': [
        {
          'title': 'Rangmanch 2025',
          'date': 'Mar 28',
          'time': '6:00 PM',
          'location': 'College Auditorium',
          'tag': 'Annual Play',
          'color': Color(0xFF6B0F0F),
        },
        {
          'title': 'Street Play — Social Awareness',
          'date': 'Apr 5',
          'time': '11:00 AM',
          'location': 'College Ground',
          'tag': 'Street Play',
          'color': Color(0xFF3d1a05),
        },
      ],
      'pastEvents': [
        {
          'title': 'Kahaani 2024',
          'date': 'Feb 14, 2024',
          'description': 'Emotional drama production watched by 400+ audience.',
          'tag': 'Production',
        },
        {
          'title': 'Nukkad Natak — Water Crisis',
          'date': 'Oct 2, 2023',
          'description': 'Street play on water conservation at campus entrance.',
          'tag': 'Street Play',
        },
      ],
    },

    // ── SGM ──
    'SGM': {
      'tagline': 'KNOWLEDGE FOR ALL.',
      'bannerColor': [Color(0xFF1a0d05), Color(0xFF3d2a0a), Color(0xFF6B3d0d)],
      'stats': {'Members': 65, 'Sessions': 20, 'Awards': 2},
      'statIcons': {'Members': '👥', 'Sessions': '📚', 'Awards': '🏆'},
      'about':
          'SGM — Student Gyan Movement — is dedicated to democratizing knowledge among students. We organize peer learning sessions, mentorship programs, and knowledge-sharing workshops to help every student grow.',
      'founded': 'Est. 2018',
      'faculty': 'Dr. Amit Verma',
      'location': 'Library Block',
      'members': [
        {
          'name': 'Nikhil Joshi',
          'role': 'President',
          'avatar': '👨‍🏫',
          'branch': 'CSE 4th Year',
        },
        {
          'name': 'Meera Iyer',
          'role': 'Secretary',
          'avatar': '👩‍💼',
          'branch': 'IT 3rd Year',
        },
        {
          'name': 'Ayaan Sheikh',
          'role': 'Event Head',
          'avatar': '👨‍🎓',
          'branch': 'ECE 2nd Year',
        },
        {
          'name': 'Pooja Rao',
          'role': 'Member',
          'avatar': '👩‍🎓',
          'branch': 'CSE 2nd Year',
        },
        {
          'name': 'Rohan Das',
          'role': 'Member',
          'avatar': '👨‍🎓',
          'branch': 'IT 1st Year',
        },
      ],
      'upcoming': [
        {
          'title': 'GATE Prep Seminar',
          'date': 'Mar 20',
          'time': '4:00 PM',
          'location': 'Seminar Hall',
          'tag': 'Seminar',
          'color': Color(0xFF6B3d0d),
        },
        {
          'title': 'Resume Building Workshop',
          'date': 'Apr 1',
          'time': '3:00 PM',
          'location': 'LT-1',
          'tag': 'Workshop',
          'color': Color(0xFF2a1a05),
        },
      ],
      'pastEvents': [
        {
          'title': 'Placement Prep Bootcamp',
          'date': 'Dec 5, 2023',
          'description': 'Week-long placement preparation series for final years.',
          'tag': 'Bootcamp',
        },
        {
          'title': 'Open Mic: Share Your Knowledge',
          'date': 'Sep 18, 2023',
          'description': 'Students presented on topics they are passionate about.',
          'tag': 'Open Mic',
        },
      ],
    },

    // ── E-Cell ──
    'E-Cell': {
      'tagline': 'BUILD. LAUNCH. DISRUPT.',
      'bannerColor': [Color(0xFF1a1a05), Color(0xFF3a3a0a), Color(0xFF3d3d0d)],
      'stats': {'Members': 72, 'Startups': 5, 'Awards': 4},
      'statIcons': {'Members': '👥', 'Startups': '🚀', 'Awards': '🏆'},
      'about':
          'E-Cell drives the entrepreneurial spirit at IIITM. From ideation to execution, we help students build startups, connect with mentors, and pitch their ideas to real investors.',
      'founded': 'Est. 2012',
      'faculty': 'Dr. Sunita Rao',
      'location': 'Innovation Hub',
      'members': [
        {
          'name': 'Siddharth Bhat',
          'role': 'President',
          'avatar': '👨‍💼',
          'branch': 'MBA 2nd Year',
        },
        {
          'name': 'Ananya Mehta',
          'role': 'VP',
          'avatar': '👩‍💼',
          'branch': 'CSE 3rd Year',
        },
        {
          'name': 'Kabir Saxena',
          'role': 'Design Head',
          'avatar': '🎨',
          'branch': 'IT 2nd Year',
        },
      ],
      'upcoming': [
        {
          'title': 'Startup Pitch Day',
          'date': 'Apr 10',
          'time': '10:00 AM',
          'location': 'Seminar Hall',
          'tag': 'Pitching',
          'color': Color(0xFF3d3d0d),
        },
      ],
      'pastEvents': [
        {
          'title': 'Entrepreneurship Summit 2024',
          'date': 'Mar 1, 2024',
          'description': 'Annual summit with 3 investor panels and 10 startup pitches.',
          'tag': 'Summit',
        },
      ],
    },

    // ── ASAF ──
    'ASAF': {
      'tagline': 'EXPLORE. LEARN. GROW.',
      'bannerColor': [Color(0xFF0a0518), Color(0xFF150d30), Color(0xFF1a0d3d)],
      'stats': {'Members': 60, 'Projects': 6, 'Awards': 2},
      'statIcons': {'Members': '👥', 'Projects': '🔬', 'Awards': '🏆'},
      'about':
          'ASAF promotes technical expertise and managerial skills through peer-learning. We bridge the gap between academics and industry through collaborative projects and expert talks.',
      'founded': 'Est. 2013',
      'faculty': 'Dr. Mohan Lal',
      'location': 'Research Block',
      'members': [
        {
          'name': 'Tanmay Roy',
          'role': 'President',
          'avatar': '👨‍🚀',
          'branch': 'ECE 4th Year',
        },
        {
          'name': 'Ishaan Kapoor',
          'role': 'Core Member',
          'avatar': '👨‍💻',
          'branch': 'CSE 3rd Year',
        },
      ],
      'upcoming': [
        {
          'title': 'Research Paper Reading Club',
          'date': 'Mar 18',
          'time': '5:00 PM',
          'location': 'Conference Room',
          'tag': 'Discussion',
          'color': Color(0xFF1a0d3d),
        },
      ],
      'pastEvents': [
        {
          'title': 'Industry Talk: ISRO Scientist',
          'date': 'Nov 20, 2023',
          'description': 'Inspiring session with a senior ISRO scientist.',
          'tag': 'Talk',
        },
      ],
    },

    // ── Rotaract ──
    'Rotaract': {
      'tagline': 'SERVICE ABOVE SELF.',
      'bannerColor': [Color(0xFF051a05), Color(0xFF0d3d0d), Color(0xFF1a6B1a)],
      'stats': {'Members': 90, 'Drives': 15, 'Awards': 5},
      'statIcons': {'Members': '👥', 'Drives': '🤝', 'Awards': '🏆'},
      'about':
          'Rotaract Club at IIITM is committed to community service and social impact. We organize blood donation drives, cleanliness campaigns, and support local schools and NGOs.',
      'founded': 'Est. 2011',
      'faculty': 'Dr. Kavita Singh',
      'location': 'Student Activity Center',
      'members': [
        {
          'name': 'Riya Sharma',
          'role': 'President',
          'avatar': '👩‍🦰',
          'branch': 'MBA 2nd Year',
        },
        {
          'name': 'Aman Tiwari',
          'role': 'Secretary',
          'avatar': '👨‍🎓',
          'branch': 'CSE 3rd Year',
        },
      ],
      'upcoming': [
        {
          'title': 'Blood Donation Drive',
          'date': 'Mar 25',
          'time': '9:00 AM',
          'location': 'College Ground',
          'tag': 'Social Drive',
          'color': Color(0xFF1a6B1a),
        },
      ],
      'pastEvents': [
        {
          'title': 'School Outreach Program',
          'date': 'Jan 26, 2024',
          'description': 'Taught basic digital literacy to 80 school students.',
          'tag': 'Outreach',
        },
      ],
    },

    // ── Beathoppers ──
    'Beathoppers': {
      'tagline': 'FEEL THE RHYTHM.',
      'bannerColor': [Color(0xFF0a0a05), Color(0xFF1f1f0a), Color(0xFF3d3d1a)],
      'stats': {'Members': 55, 'Performances': 10, 'Awards': 4},
      'statIcons': {'Members': '👥', 'Performances': '🎵', 'Awards': '🏆'},
      'about':
          'Beathoppers is the official dance society of IIITM. We celebrate movement, music, and culture through classical, contemporary, and hip-hop dance forms.',
      'founded': 'Est. 2014',
      'faculty': 'Ms. Deepa Nair',
      'location': 'Gymnasium',
      'members': [
        {
          'name': 'Zara Ahmed',
          'role': 'Choreographer',
          'avatar': '💃',
          'branch': 'ECE 3rd Year',
        },
        {
          'name': 'Rishi Pillai',
          'role': 'Co-Choreographer',
          'avatar': '🕺',
          'branch': 'IT 2nd Year',
        },
      ],
      'upcoming': [
        {
          'title': 'Spandan Dance Fest',
          'date': 'Apr 15',
          'time': '5:00 PM',
          'location': 'Open Air Theatre',
          'tag': 'Performance',
          'color': Color(0xFF3d3d1a),
        },
      ],
      'pastEvents': [
        {
          'title': 'Freshers\' Welcome Night',
          'date': 'Aug 20, 2023',
          'description': 'High-energy performance to welcome the new batch.',
          'tag': 'Performance',
        },
      ],
    },

    // ── Hindi Club ──
    'Hindi Club': {
      'tagline': 'भाषा की शक्ति।',
      'bannerColor': [Color(0xFF1a0a05), Color(0xFF3d1f0a), Color(0xFF4a2a0a)],
      'stats': {'Members': 40, 'Events': 8, 'Awards': 1},
      'statIcons': {'Members': '👥', 'Events': '📝', 'Awards': '🏆'},
      'about':
          'Hindi Club promotes Hindi language, literature, and culture on campus. We celebrate the richness of Hindi through poetry, debates, storytelling, and literary festivals.',
      'founded': 'Est. 2016',
      'faculty': 'Dr. Neha Pandey',
      'location': 'Humanities Block',
      'members': [
        {
          'name': 'Vivek Tripathi',
          'role': 'President',
          'avatar': '📖',
          'branch': 'MBA 1st Year',
        },
        {
          'name': 'Shruti Bajpai',
          'role': 'Literary Head',
          'avatar': '✍️',
          'branch': 'CSE 2nd Year',
        },
      ],
      'upcoming': [
        {
          'title': 'Kavya Sandhya — Poetry Evening',
          'date': 'Mar 30',
          'time': '6:30 PM',
          'location': 'Seminar Hall',
          'tag': 'Poetry',
          'color': Color(0xFF4a2a0a),
        },
      ],
      'pastEvents': [
        {
          'title': 'Hindi Diwas Celebration',
          'date': 'Sep 14, 2023',
          'description': 'Essay, debate and poetry competitions on Hindi Diwas.',
          'tag': 'Celebration',
        },
      ],
    },
  };

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(() {
      final collapsed = _scrollController.offset > 180;
      if (collapsed != _heroCollapsed) {
        setState(() => _heroCollapsed = collapsed);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // ── Helper: get extras for current club ──
  Map<String, dynamic> get _extras =>
      _clubExtras[widget.club['name']] ?? {};

  // ── Helper: get gradient colors ──
  List<Color> get _gradientColors {
    final extra = _extras;
    if (extra.containsKey('bannerColor')) {
      return List<Color>.from(extra['bannerColor']);
    }
    return List<Color>.from(widget.club['gradient']);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      body: Stack(
        children: [
          // ── Main scrollable content ──
          CustomScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            slivers: [
              // ── Hero section ──
              SliverToBoxAdapter(child: _buildHero()),

              // ── Tab bar (sticky) ──
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabBarDelegate(
                  tabs: _tabs,
                  selectedIndex: _selectedTab,
                  onTabSelected: (i) => setState(() => _selectedTab = i),
                  gradientColors: _gradientColors,
                ),
              ),

              // ── Tab content ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: _buildTabContent(),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          ),

          // ── Back button ──
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.45),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.15)),
                ),
                child: const Icon(
                  Icons.arrow_back,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),

          // ── More options button ──
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            right: 16,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.45),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.15)),
              ),
              child: const Icon(
                Icons.more_horiz,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // HERO SECTION
  // ══════════════════════════════════════════
  Widget _buildHero() {
    final extras = _extras;
    final stats = extras['stats'] as Map<String, dynamic>? ?? {};
    final statIcons = extras['statIcons'] as Map<String, dynamic>? ?? {};
    final tagline = extras['tagline'] as String? ?? '';

    return Container(
      height: 280,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _gradientColors,
        ),
      ),
      child: Stack(
        children: [
          // Subtle pattern overlay
          Positioned.fill(
            child: Opacity(
              opacity: 0.04,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 8,
                ),
                itemCount: 80,
                itemBuilder: (_, __) => Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 0.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),

          // Content
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                children: [
                  // Club emoji
                  Text(
                    widget.club['emoji'] ?? '🏛️',
                    style: const TextStyle(fontSize: 48),
                  ),

                  const SizedBox(height: 8),

                  // Club name
                  Text(
                    widget.club['name'] ?? '',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontStyle: FontStyle.italic,
                      letterSpacing: 0.5,
                    ),
                  ),

                  const SizedBox(height: 4),

                  // Tagline
                  Text(
                    tagline,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withOpacity(0.6),
                      letterSpacing: 2.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Stats row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: stats.entries.map((entry) {
                      final icon = statIcons[entry.key] ?? '📊';
                      return Column(
                        children: [
                          Text(
                            '${entry.value}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            entry.key.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9,
                              color: Colors.white.withOpacity(0.55),
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // TAB CONTENT ROUTER
  // ══════════════════════════════════════════
  Widget _buildTabContent() {
    switch (_selectedTab) {
      case 0:
        return _buildAboutTab();
      case 1:
        return _buildMembersTab();
      case 2:
        return _buildUpcomingTab();
      case 3:
        return _buildPastEventsTab();
      default:
        return _buildAboutTab();
    }
  }

  // ══════════════════════════════════════════
  // TAB 1 — ABOUT
  // ══════════════════════════════════════════
  Widget _buildAboutTab() {
    final extras = _extras;
    final about = extras['about'] as String? ?? 'No description available.';
    final founded = extras['founded'] as String? ?? '';
    final faculty = extras['faculty'] as String? ?? '';
    final location = extras['location'] as String? ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // About card
        Container(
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
                about,
                style: TextStyle(
                  fontSize: 13.5,
                  color: Colors.white.withOpacity(0.75),
                  height: 1.65,
                ),
              ),

              const SizedBox(height: 16),

              // Info chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (founded.isNotEmpty)
                    _buildChip('🏆 $founded'),
                  if (faculty.isNotEmpty)
                    _buildChip('👨‍🏫 $faculty'),
                  if (location.isNotEmpty)
                    _buildChip('📍 $location'),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Our Cast / Core Team header
        _buildSectionHeader('Our Team', 'VIEW ALL'),

        const SizedBox(height: 12),

        // Horizontal members preview
        SizedBox(
          height: 90,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: (_extras['members'] as List?)?.length ?? 0,
            itemBuilder: (context, index) {
              final member =
                  (_extras['members'] as List)[index] as Map<String, dynamic>;
              return _buildMemberAvatarCard(member);
            },
          ),
        ),

        const SizedBox(height: 24),

        // Upcoming events preview
        _buildSectionHeader('Upcoming Events', 'VIEW ALL'),

        const SizedBox(height: 12),

        ...(_extras['upcoming'] as List? ?? []).map((event) {
          return _buildUpcomingEventCard(event as Map<String, dynamic>);
        }),
      ],
    );
  }

  // ══════════════════════════════════════════
  // TAB 2 — MEMBERS
  // ══════════════════════════════════════════
  Widget _buildMembersTab() {
    final members = (_extras['members'] as List? ?? [])
        .cast<Map<String, dynamic>>();

    if (members.isEmpty) {
      return _buildEmptyState('👥', 'No members listed yet');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Core team header
        _buildSectionHeader('Core Team', '${members.length} Members'),

        const SizedBox(height: 14),

        ...members.map((member) => _buildMemberListCard(member)),
      ],
    );
  }

  // ══════════════════════════════════════════
  // TAB 3 — UPCOMING EVENTS
  // ══════════════════════════════════════════
  Widget _buildUpcomingTab() {
    final events = (_extras['upcoming'] as List? ?? [])
        .cast<Map<String, dynamic>>();

    if (events.isEmpty) {
      return _buildEmptyState('📅', 'No upcoming events');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Upcoming Events', '${events.length} Events'),

        const SizedBox(height: 14),

        ...events.map((event) => _buildUpcomingEventCard(event)),
      ],
    );
  }

  // ══════════════════════════════════════════
  // TAB 4 — PAST EVENTS
  // ══════════════════════════════════════════
  Widget _buildPastEventsTab() {
    final events = (_extras['pastEvents'] as List? ?? [])
        .cast<Map<String, dynamic>>();

    if (events.isEmpty) {
      return _buildEmptyState('🗂️', 'No past events recorded');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Past Events', '${events.length} Events'),

        const SizedBox(height: 14),

        ...events.map((event) => _buildPastEventCard(event)),
      ],
    );
  }

  // ══════════════════════════════════════════
  // REUSABLE WIDGETS
  // ══════════════════════════════════════════

  // ── Section header ──
  Widget _buildSectionHeader(String title, String action) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 3,
              height: 16,
              decoration: BoxDecoration(
                color: const Color(0xFFD4A017),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        Text(
          action,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFFD4A017),
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  // ── Info chip ──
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
          color: Colors.white.withOpacity(0.65),
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  // ── Member avatar card (horizontal list) ──
  Widget _buildMemberAvatarCard(Map<String, dynamic> member) {
    return Container(
      width: 70,
      margin: const EdgeInsets.only(right: 12),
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
              child: Text(
                member['avatar'] ?? '👤',
                style: const TextStyle(fontSize: 24),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            member['name']?.split(' ')[0] ?? '',
            style: TextStyle(
              fontSize: 10,
              color: Colors.white.withOpacity(0.65),
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          Text(
            member['role'] ?? '',
            style: TextStyle(
              fontSize: 9,
              color: Colors.white.withOpacity(0.35),
            ),
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ── Member list card (full members tab) ──
  Widget _buildMemberListCard(Map<String, dynamic> member) {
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
          // Avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF252525),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Center(
              child: Text(
                member['avatar'] ?? '👤',
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Name + branch
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member['name'] ?? '',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  member['branch'] ?? '',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withOpacity(0.4),
                  ),
                ),
              ],
            ),
          ),

          // Role badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFD4A017).withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: const Color(0xFFD4A017).withOpacity(0.25),
              ),
            ),
            child: Text(
              member['role'] ?? '',
              style: const TextStyle(
                fontSize: 9,
                color: Color(0xFFD4A017),
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Upcoming event card ──
  Widget _buildUpcomingEventCard(Map<String, dynamic> event) {
    final eventColor = event['color'] as Color? ?? const Color(0xFF1A1A1A);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            eventColor.withOpacity(0.6),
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
            // Date box
            Container(
              width: 44,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Text(
                    (event['date'] as String? ?? '').split(' ').length > 1
                        ? (event['date'] as String).split(' ')[0]
                        : '',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white.withOpacity(0.5),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    (event['date'] as String? ?? '').split(' ').length > 1
                        ? (event['date'] as String).split(' ')[1]
                        : (event['date'] ?? ''),
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event['title'] ?? '',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 10,
                        color: Colors.white.withOpacity(0.4),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        event['time'] ?? '',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.white.withOpacity(0.4),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.location_on_outlined,
                        size: 10,
                        color: Colors.white.withOpacity(0.4),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          event['location'] ?? '',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.white.withOpacity(0.4),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Tag
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Text(
                event['tag'] ?? '',
                style: TextStyle(
                  fontSize: 9,
                  color: Colors.white.withOpacity(0.6),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Past event card ──
  Widget _buildPastEventCard(Map<String, dynamic> event) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left accent line
          Container(
            width: 3,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        event['title'] ?? '',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    // Tag
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        event['tag'] ?? '',
                        style: TextStyle(
                          fontSize: 9,
                          color: Colors.white.withOpacity(0.45),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  event['description'] ?? '',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.white.withOpacity(0.45),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  event['date'] ?? '',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white.withOpacity(0.28),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Empty state ──
  Widget _buildEmptyState(String emoji, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 40)),
            const SizedBox(height: 12),
            Text(
              message,
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withOpacity(0.35),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════
// STICKY TAB BAR DELEGATE
// ══════════════════════════════════════════
class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final List<Color> gradientColors;

  _TabBarDelegate({
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
    required this.gradientColors,
  });

  @override
  double get minExtent => 50;

  @override
  double get maxExtent => 50;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: const Color(0xFF0D0D0D),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: List.generate(tabs.length, (index) {
                  final isSelected = index == selectedIndex;
                  return GestureDetector(
                    onTap: () => onTabSelected(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 6, top: 8, bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFFD4A017)
                            : Colors.white.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFFD4A017)
                              : Colors.white.withOpacity(0.08),
                        ),
                      ),
                      child: Text(
                        tabs[index],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? Colors.black
                              : Colors.white.withOpacity(0.55),
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          // Bottom divider
          Container(
            height: 1,
            color: Colors.white.withOpacity(0.06),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_TabBarDelegate oldDelegate) {
    return oldDelegate.selectedIndex != selectedIndex;
  }
}