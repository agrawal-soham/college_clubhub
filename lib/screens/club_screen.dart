import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/club_model.dart';
import '../providers/user_membership_provider.dart';
import '../services/firestore_service.dart';
import '../utils/theme.dart';
import 'club_detail_screen.dart';
import 'club_form_screen.dart';
import '../widgets/glass_card.dart';

class ClubScreen extends StatefulWidget {
  const ClubScreen({super.key});

  @override
  State<ClubScreen> createState() => _ClubScreenState();
}

class _ClubScreenState extends State<ClubScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  late Future<List<Club>> _clubsFuture;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _clubsFuture = _firestoreService.getAllClubs();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshClubs() async {
    final future = _firestoreService.getAllClubs();
    setState(() {
      _clubsFuture = future;
    });
    try {
      await future;
    } catch (_) {}
  }

  Future<void> _openClubForm() async {
    final memberships = context.read<UserMembershipProvider>();
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<UserMembershipProvider>.value(
          value: memberships,
          child: const ClubFormScreen(),
        ),
      ),
    );

    if (result == null) {
      return;
    }

    await _refreshClubs();

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Club created.'),
        backgroundColor: Color(0xFF1F1F1F),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: context.watch<UserMembershipProvider>().isAppAdmin
          ? FloatingActionButton(
              onPressed: _openClubForm,
              backgroundColor: isLight ? t.accent : const Color(0xFFD4A017),
              child: const Icon(Icons.add, color: Colors.black),
            )
          : null,
      body: SafeArea(
        child: FutureBuilder<List<Club>>(
          future: _clubsFuture,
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

            final clubs = snapshot.data ?? <Club>[];
            final grouped = _groupByCategory(clubs);

            return RefreshIndicator(
              color: isLight ? t.accent : const Color(0xFFD4A017),
              onRefresh: _refreshClubs,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'All Clubs',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isLight ? t.primaryText : Colors.white,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isLight
                              ? const Color(0xFFFDF3D7)
                              : const Color(0xFFD4A017).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isLight
                                ? t.accent
                                : const Color(0xFFD4A017).withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          '${clubs.length} Clubs',
                          style: TextStyle(
                            fontSize: 11,
                            color: isLight
                                ? const Color(0xFF8A6910)
                                : const Color(0xFFD4A017),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchController,
                    style: TextStyle(
                      color: isLight ? t.primaryText : Colors.white,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search clubs...',
                      hintStyle: TextStyle(
                        color: isLight
                            ? t.secondaryText
                            : Colors.white.withOpacity(0.5),
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: isLight
                            ? t.secondaryText
                            : Colors.white.withOpacity(0.5),
                      ),
                      filled: true,
                      fillColor: isLight
                          ? t.inputBackground
                          : const Color(0xFF1A1A1A),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: isLight
                              ? t.border
                              : Colors.white.withOpacity(0.1),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: isLight
                              ? t.border
                              : Colors.white.withOpacity(0.1),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: isLight ? t.accent : const Color(0xFFD4A017),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (grouped.isEmpty)
                    _buildEmptyState()
                  else
                    ...grouped.entries.map(
                      (entry) => _buildCategorySection(entry.key, entry.value),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Map<String, List<Club>> _groupByCategory(List<Club> clubs) {
    final grouped = <String, List<Club>>{};
    for (final club in clubs) {
      if (_searchQuery.isNotEmpty &&
          !club.name.toLowerCase().contains(_searchQuery)) {
        continue;
      }
      grouped.putIfAbsent(club.category, () => <Club>[]).add(club);
    }
    for (final entry in grouped.values) {
      entry.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
    }
    return grouped;
  }

  Widget _buildCategorySection(String category, List<Club> clubs) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Row(
          children: [
            Container(
              width: 4,
              height: 20,
              decoration: BoxDecoration(
                color: isLight ? t.accent : const Color(0xFFD4A017),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              category,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: isLight ? t.primaryText : Colors.white,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '(${clubs.length})',
              style: TextStyle(
                fontSize: 12,
                color: isLight
                    ? t.secondaryText
                    : Colors.white.withOpacity(0.35),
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
            childAspectRatio: 0.85,
          ),
          itemCount: clubs.length,
          itemBuilder: (context, index) => _buildClubCard(clubs[index]),
        ),
      ],
    );
  }

  Widget _buildClubCard(Club club) {
    final t = context.appTokens;
    final isLight = context.isLightMode;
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
          await _refreshClubs();
          if (!mounted) {
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result == 'deleted' ? 'Club deleted.' : 'Club updated.',
              ),
              backgroundColor: isLight ? t.surface : const Color(0xFF1F1F1F),
            ),
          );
        }
      },
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        borderRadius: 18,
        clubName: club.name, // ← ADD
        memberCount: club.memberCount,
        imageAssetPath: club.imageAssetPath,
        child: const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildEmptyState() {
    final t = context.appTokens;
    final isLight = context.isLightMode;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: isLight ? t.surface : const Color(0xFF1F1F1F),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isLight ? t.border : Colors.white.withOpacity(0.07),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.groups_outlined,
            size: 42,
            color: isLight ? t.accent : const Color(0xFFD4A017),
          ),
          const SizedBox(height: 16),
          Text(
            'No clubs found.',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isLight ? t.primaryText : Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create a club with the executive button or add documents in Firestore.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: isLight ? t.secondaryText : Colors.white.withOpacity(0.5),
            ),
          ),
        ],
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
            Text(
              'Could not load clubs.',
              style: TextStyle(
                color: context.isLightMode
                    ? context.appTokens.primaryText
                    : Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please verify the clubs collection and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.isLightMode
                    ? context.appTokens.secondaryText
                    : Colors.white.withOpacity(0.55),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _refreshClubs,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.isLightMode
                    ? context.appTokens.accent
                    : const Color(0xFFD4A017),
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
