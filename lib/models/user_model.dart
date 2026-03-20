class UserModel {
  final String uid;
  final String name;
  final String email;
  final String avatarUrl;
  final bool isAdmin;
  final bool isExecutive;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.avatarUrl,
    this.isAdmin = false,
    this.isExecutive = false,
  });

  factory UserModel.fromFirestore(Map<String, dynamic> data, String uid) {
    return UserModel(
      uid: uid,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      avatarUrl: data['avatarUrl'] ?? '',
      isAdmin: data['isAdmin'] == true,
      isExecutive: data['isExecutive'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'avatarUrl': avatarUrl,
      'isAdmin': isAdmin,
      'isExecutive': isExecutive,
    };
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? avatarUrl,
    bool? isAdmin,
    bool? isExecutive,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isAdmin: isAdmin ?? this.isAdmin,
      isExecutive: isExecutive ?? this.isExecutive,
    );
  }
}
