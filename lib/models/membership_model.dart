class MembershipModel {
  final String id;
  final String userId;
  final String clubId;
  final String role;

  const MembershipModel({
    required this.id,
    required this.userId,
    required this.clubId,
    required this.role,
  });

  factory MembershipModel.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    return MembershipModel(
      id: id,
      userId: data['userId']?.toString() ?? '',
      clubId: data['clubId']?.toString() ?? '',
      role: data['role']?.toString() ?? 'Member',
    );
  }
}
