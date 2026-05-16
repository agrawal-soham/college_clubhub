import 'package:flutter/material.dart';

import '../utils/app_formatters.dart';

class Club {
  final String id;
  final String name;
  final String emoji;
  final String category;
  final String role;
  final int memberCount;
  final String description;
  final String tagline;
  final String founded;
  final String faculty;
  final String location;
  final List<Color> cardGradient;
  final List<Color> bannerGradient;
  final String? imageAssetPath;

  const Club({
    required this.id,
    required this.name,
    required this.emoji,
    required this.category,
    required this.role,
    required this.memberCount,
    required this.description,
    required this.tagline,
    required this.founded,
    required this.faculty,
    required this.location,
    required this.cardGradient,
    required this.bannerGradient,
    this.imageAssetPath,
  });

  factory Club.fromFirestore(
    Map<String, dynamic> data,
    String id, {
    String role = 'Member',
  }) {
    final category = data['category']?.toString() ?? 'Other';
    final fallbackGradient = _fallbackGradient(category);
    final cardGradient = parseColorList(
      data['cardGradient'] ?? data['gradientColors'] ?? data['gradient'],
      fallback: fallbackGradient,
    );

    return Club(
      id: id,
      name: data['name']?.toString() ?? '',
      emoji: data['emoji']?.toString() ?? '#',
      category: category,
      role: role,
      memberCount: _parseCount(
        data['memberCount'] ?? data['membersCount'] ?? data['members'],
      ),
      description:
          data['description']?.toString() ?? data['about']?.toString() ?? '',
      tagline: data['tagline']?.toString() ?? '',
      founded:
          data['founded']?.toString() ?? data['established']?.toString() ?? '',
      faculty:
          data['faculty']?.toString() ??
          data['facultyAdvisor']?.toString() ??
          '',
      location: data['location']?.toString() ?? data['venue']?.toString() ?? '',
      cardGradient: cardGradient,
      bannerGradient: parseColorList(
        data['bannerGradient'] ?? data['bannerColors'] ?? data['bannerColor'],
        fallback: cardGradient,
      ),
      imageAssetPath:
          (id.toLowerCase() == 'aasf' ||
              data['name']?.toString().toLowerCase() == 'aasf')
          ? 'assets/aasf.png'
          : data['imageAssetPath']?.toString(),
    );
  }

  Club copyWith({String? role}) {
    return Club(
      id: id,
      name: name,
      emoji: emoji,
      category: category,
      role: role ?? this.role,
      memberCount: memberCount,
      description: description,
      tagline: tagline,
      founded: founded,
      faculty: faculty,
      location: location,
      cardGradient: cardGradient,
      bannerGradient: bannerGradient,
      imageAssetPath: imageAssetPath,
    );
  }

  static int _parseCount(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value) ?? 0;
    }
    return 0;
  }

  static List<Color> _fallbackGradient(String category) {
    switch (category.toLowerCase()) {
      case 'technical':
        return const [Color(0xFF050A1A), Color(0xFF1A2A6B)];
      case 'cultural':
        return const [Color(0xFF1A0505), Color(0xFF6B0F0F)];
      case 'student welfare':
        return const [Color(0xFF051A05), Color(0xFF1A6B1A)];
      case 'sports':
        return const [Color(0xFF05141A), Color(0xFF0F4C6B)];
      default:
        return const [Color(0xFF1A1A1A), Color(0xFF3D3D3D)];
    }
  }
}
