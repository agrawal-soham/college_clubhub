import 'package:cloud_firestore/cloud_firestore.dart';

class CreateClubRequest {
  final String name;
  final String emoji;
  final String category;
  final String description;
  final String tagline;
  final String founded;
  final String faculty;
  final String location;
  final List<int> cardGradientValues;
  final List<int> bannerGradientValues;

  const CreateClubRequest({
    required this.name,
    required this.emoji,
    required this.category,
    required this.description,
    required this.tagline,
    required this.founded,
    required this.faculty,
    required this.location,
    required this.cardGradientValues,
    required this.bannerGradientValues,
  });

  Map<String, dynamic> toFirestore(String actorUid) {
    return {
      'name': name.trim(),
      'emoji': emoji.trim(),
      'category': category.trim(),
      'description': description.trim(),
      'tagline': tagline.trim(),
      'founded': founded.trim(),
      'faculty': faculty.trim(),
      'location': location.trim(),
      'memberCount': 0,
      'cardGradient': List<int>.from(cardGradientValues),
      'bannerGradient': List<int>.from(bannerGradientValues),
      'createdBy': actorUid.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
