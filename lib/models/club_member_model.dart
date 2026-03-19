class ClubMember {
  final String id;
  final String name;
  final String role;
  final String avatar;
  final String branch;

  const ClubMember({
    required this.id,
    required this.name,
    required this.role,
    required this.avatar,
    required this.branch,
  });

  factory ClubMember.fromFirestore(Map<String, dynamic> data, String id) {
    final name = data['name']?.toString() ?? '';

    return ClubMember(
      id: id,
      name: name,
      role: data['role']?.toString() ?? 'Member',
      avatar: data['avatar']?.toString() ?? _initialFromName(name),
      branch: data['branch']?.toString() ?? '',
    );
  }

  String get shortName {
    if (name.trim().isEmpty) {
      return 'Member';
    }
    return name.trim().split(' ').first;
  }

  static String _initialFromName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return '?';
    }
    return trimmed[0].toUpperCase();
  }
}
