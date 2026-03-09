import 'package:flutter/material.dart';

class ClubScreen extends StatefulWidget {
  const ClubScreen({super.key});

  @override
  State<ClubScreen> createState() => _ClubScreenState();
}

class _ClubScreenState extends State<ClubScreen> {
  // ── All clubs data ──
  final List<Map<String, dynamic>> _allClubs = [
    // Technical
    {
      'id': 'ieee',
      'name': 'IEEE',
      'emoji': '\u26a1',
      'category': 'Technical',
      // UI-only fields below (not stored in Firestore)
      'members': 14,
      'description':
          'A vibrant technical community fostering innovation, research, and professional development',
      'gradient': [Color(0xFF050a1a), Color(0xFF1a2a6B)],
      // backend schema fields
      'role': 'Member',
    },
    {
      'id': 'asaf',
      'name': 'ASAF',
      'emoji': '\ud83d\ude80',
      'category': 'Technical',
      'members': 60,
      'description':
          'Promotes technical expertise and managerial skills through a peer-learning environment',
      'gradient': [Color(0xFF0a0518), Color(0xFF1a0d3d)],
      'role': 'Member',
    },
    {
      'id': 'ecell',
      'name': 'E-Cell',
      'emoji': '\ud83d\udca1',
      'category': 'Technical',
      'members': 72,
      'description': 'Entrepreneurship & startup culture',
      'gradient': [Color(0xFF1a1a05), Color(0xFF3d3d0d)],
      'role': 'Member',
    },

    // Cultural
    {
      'id': 'manchatantra',
      'name': 'Manchatantra',
      'emoji': '\ud83c\udfad',
      'category': 'Cultural',
      'members': 48,
      'description': 'Theatre, drama & performing arts',
      'gradient': [Color(0xFF1a0505), Color(0xFF6B0F0F)],
      'role': 'Member',
    },
    {
      'id': 'beathoppers',
      'name': 'Beathoppers',
      'emoji': '\ud83c\udfb5',
      'category': 'Cultural',
      'members': 55,
      'description': 'Dance Society',
      'gradient': [Color(0xFF0a0a05), Color(0xFF3d3d1a)],
      'role': 'Member',
    },

    // Student Welfare
    {
      'id': 'rotaract',
      'name': 'Rotaract',
      'emoji': '\ud83e\udd1d',
      'category': 'Student Welfare',
      'members': 90,
      'description': 'Community service & social impact',
      'gradient': [Color(0xFF051a05), Color(0xFF1a6B1a)],
      'role': 'Member',
    },
    {
      'id': 'sgm',
      'name': 'SGM',
      'emoji': '\ud83c\udf1f',
      'category': 'Student Welfare',
      'members': 65,
      'description': 'Student Gyan Movement',
      'gradient': [Color(0xFF1a0d05), Color(0xFF6B3d0d)],
      'role': 'Member',
    },

    // Others
    {
      'id': 'hindi_club',
      'name': 'Hindi Club',
      'emoji': '\ud83d\udcdd',
      'category': 'Others',
      'members': 40,
      'description': 'Hindi language & literature',
      'gradient': [Color(0xFF1a0a05), Color(0xFF4a2a0a)],
      'role': 'Member',
    },
  ];

  // ── Category colors ──
  final Map<String, Color> _categoryColors = {
    'Technical': Color(0xFF1a2a6B),
    'Cultural': Color(0xFF6B0F0F),
    'Student Welfare': Color(0xFF1a6B1a),
    'Others': Color(0xFF4a2a0a),
  };

  // ── Category emojis ──
  final Map<String, String> _categoryEmojis = {
    'Technical': '\ud83d\udcbb',
    'Cultural': '\ud83c\udfad',
    'Student Welfare': '\ud83e\udd1d',
    'Others': '\ud83d\udccc',
  };

  // ── Get clubs by category ──
  List<Map<String, dynamic>> _getClubsByCategory(String category) {
    return _allClubs.where((c) => c['category'] == category).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      body: SafeArea(
        child: Column(
          children: [
            // ── HEADER ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'All Clubs',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4A017).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFD4A017).withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      '${_allClubs.length} Clubs',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFD4A017),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // ── END HEADER ──

            // ── SCROLLABLE CONTENT ──
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...[
                      'Technical',
                      'Cultural',
                      'Student Welfare',
                      'Others',
                    ].map((category) => _buildCategorySection(category)),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── CATEGORY SECTION BUILDER ──
  Widget _buildCategorySection(String category) {
    final clubs = _getClubsByCategory(category);
    final color = _categoryColors[category] ?? const Color(0xFF333333);
    final emoji = _categoryEmojis[category] ?? '\ud83d\udccc';

    // Skip empty categories
    if (clubs.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),

        // Category header
        Row(
          children: [
            Container(
              width: 4,
              height: 20,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            Text(
              category,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '(${clubs.length})',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withOpacity(0.35),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.3,
          ),
          itemCount: clubs.length,
          itemBuilder: (context, index) {
            return _buildClubCard(clubs[index]);
          },
        ),
      ],
    );
  }

  // ── CLUB CARD BUILDER ──
  Widget _buildClubCard(Map<String, dynamic> club) {
    return GestureDetector(
      onTap: () {
        // TODO: Navigate to individual club screen
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: List<Color>.from(club['gradient']),
          ),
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
                  Text(club['emoji'], style: const TextStyle(fontSize: 28)),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: Text(
                      club['category'],
                      style: TextStyle(
                        fontSize: 8,
                        color: Colors.white.withOpacity(0.6),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),

              const Spacer(),

              Text(
                club['name'],
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 3),

              Row(
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 11,
                    color: Colors.white.withOpacity(0.4),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '${club['members']} members',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white.withOpacity(0.4),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
