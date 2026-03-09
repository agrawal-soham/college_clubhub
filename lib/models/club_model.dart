class Club {
  final String id;
  final String name;
  final String emoji;
  final String category;
  final String role; // "Member" or "Executive"

  Club({
    required this.id,
    required this.name,
    required this.emoji,
    required this.category,
    required this.role,
  });

  factory Club.fromFirestore(Map<String, dynamic> data, String id, String role) {
    return Club(
      id: id,
      name: data['name'] ?? '',
      emoji: data['emoji'] ?? '',
      category: data['category'] ?? '',
      role: role,
    );
  }
}