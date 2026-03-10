class Club {
  final String id;
  final String name;
  final String emoji;
  final String category;
  final String role;
  final int memberCount;
  final String description;

  const Club({
    required this.id,
    required this.name,
    required this.emoji,
    required this.category,
    required this.role,
    required this.memberCount,
    required this.description,
  });

  Club copyWith({
    String? role,
    int? memberCount,
    String? description,
  }) {
    return Club(
      id: id,
      name: name,
      emoji: emoji,
      category: category,
      role: role ?? this.role,
      memberCount: memberCount ?? this.memberCount,
      description: description ?? this.description,
    );
  }

  factory Club.fromMap(
    Map<String, dynamic> data,
    String id, {
    String role = 'Member',
  }) {
    return Club(
      id: id,
      name: data['name'] ?? '',
      emoji: data['emoji'] ?? '',
      category: data['category'] ?? '',
      role: role,
      memberCount: data['memberCount'] ?? 0,
      description: data['description'] ?? '',
    );
  }

  factory Club.fromFirestore(
    Map<String, dynamic> data,
    String id, [
    String role = 'Member',
  ]) {
    return Club.fromMap(data, id, role: role);
  }
}
