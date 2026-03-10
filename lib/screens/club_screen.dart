import 'package:flutter/material.dart';

import '../models/club_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'club_detail_screen.dart';

class ClubScreen extends StatefulWidget {
  const ClubScreen({super.key});

  @override
  State<ClubScreen> createState() => _ClubScreenState();
}

class _ClubScreenState extends State<ClubScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<_ClubDirectory> _loadData() async {
    final clubs = await _firestoreService.getAllClubs();
    final user = _authService.currentUser;
    final joinedIds = user == null
        ? <String>{}
        : (await _firestoreService.getUserClubs(user.uid))
            .map((club) => club.id)
            .toSet();
    return _ClubDirectory(clubs: clubs, joinedIds: joinedIds);
  }

  @override
  Widget build(BuildContext context) {
    final categories = <String>[
      'Technical',
      'Cultural',
      'Sports',
      'Student Welfare',
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: _firestoreService.revision,
          builder: (context, revision, child) {
            return FutureBuilder<_ClubDirectory>(
              future: _loadData(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFFD4A017)),
                  );
                }

                final data = snapshot.data!;
                final query = _searchController.text.trim().toLowerCase();
                final filtered = data.clubs.where((club) {
                  if (query.isEmpty) {
                    return true;
                  }
                  return club.name.toLowerCase().contains(query) ||
                      club.category.toLowerCase().contains(query) ||
                      club.description.toLowerCase().contains(query);
                }).toList();

                return Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          const Text(
                            'All Clubs',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${filtered.length} clubs',
                            style: const TextStyle(
                              color: Color(0xFFD4A017),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F1F1F),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) => setState(() {}),
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: 'Search clubs',
                            hintStyle: TextStyle(color: Color(0xFF777777)),
                            prefixIcon: Icon(Icons.search, color: Colors.white54),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: categories
                              .map((category) => _buildSection(
                                    context,
                                    category: category,
                                    clubs: filtered
                                        .where((club) => club.category == category)
                                        .toList(),
                                    joinedIds: data.joinedIds,
                                  ))
                              .whereType<Widget>()
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget? _buildSection(
    BuildContext context, {
    required String category,
    required List<Club> clubs,
    required Set<String> joinedIds,
  }) {
    if (clubs.isEmpty) {
      return null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SizedBox(height: 18),
        Text(
          category,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.05,
          ),
          itemCount: clubs.length,
          itemBuilder: (context, index) {
            final club = clubs[index];
            final joined = joinedIds.contains(club.id);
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
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: _gradient(club.category)),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(club.emoji, style: const TextStyle(fontSize: 28)),
                        Text(
                          joined ? 'Joined' : 'Open',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      club.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${club.memberCount} members',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.68),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ClubDirectory {
  const _ClubDirectory({
    required this.clubs,
    required this.joinedIds,
  });

  final List<Club> clubs;
  final Set<String> joinedIds;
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
