import 'package:flutter/material.dart';

import '../models/club_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class ClubDetailScreen extends StatelessWidget {
  ClubDetailScreen({
    required this.clubId,
    super.key,
  });

  final String clubId;
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();

  Future<Club?> _loadClub() async {
    final clubs = await _firestoreService.getAllClubs();
    for (final club in clubs) {
      if (club.id == clubId) {
        return club;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: _firestoreService.revision,
          builder: (context, revision, child) {
            return FutureBuilder<Club?>(
              future: _loadClub(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFFD4A017)),
                  );
                }

                final club = snapshot.data;
                if (club == null) {
                  return const Center(
                    child: Text(
                      'Club not found',
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                }

                return FutureBuilder<bool>(
                  future: user == null
                      ? Future<bool>.value(false)
                      : _firestoreService.isUserMemberOfClub(user.uid, club.id),
                  builder: (context, membershipSnapshot) {
                    final joined = membershipSnapshot.data ?? false;
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: const Icon(
                              Icons.arrow_back,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient:
                                  LinearGradient(colors: _gradient(club.category)),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  club.emoji,
                                  style: const TextStyle(fontSize: 40),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  club.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  club.description,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          _InfoRow(label: 'Category', value: club.category),
                          const SizedBox(height: 10),
                          _InfoRow(
                            label: 'Members',
                            value: '${club.memberCount}',
                          ),
                          const SizedBox(height: 10),
                          _InfoRow(
                            label: 'Status',
                            value: joined ? 'Joined' : 'Not joined',
                          ),
                          const SizedBox(height: 22),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: user == null
                                  ? null
                                  : () async {
                                      await _firestoreService.toggleMembership(
                                        user.uid,
                                        club,
                                      );
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: joined
                                    ? const Color(0xFF1F1F1F)
                                    : const Color(0xFFD4A017),
                                foregroundColor:
                                    joined ? Colors.white : Colors.black,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: Text(joined ? 'Leave Club' : 'Join Club'),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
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
