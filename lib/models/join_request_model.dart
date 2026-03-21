import 'package:cloud_firestore/cloud_firestore.dart';

class JoinRequestModel {
  final String id;
  final String userId;
  final String clubId;
  final String userName;
  final String userBranch;
  final String status;
  final DateTime createdAt;
  final String? resolvedBy;
  final DateTime? resolvedAt;

  const JoinRequestModel({
    required this.id,
    required this.userId,
    required this.clubId,
    required this.userName,
    required this.userBranch,
    required this.status,
    required this.createdAt,
    this.resolvedBy,
    this.resolvedAt,
  });

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  factory JoinRequestModel.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    return JoinRequestModel(
      id: id,
      userId: data['userId']?.toString() ?? '',
      clubId: data['clubId']?.toString() ?? '',
      userName: data['userName']?.toString() ?? '',
      userBranch: data['userBranch']?.toString() ?? '',
      status: data['status']?.toString() ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      resolvedBy: data['resolvedBy']?.toString(),
      resolvedAt: (data['resolvedAt'] as Timestamp?)?.toDate(),
    );
  }

  String get userAvatar {
    final trimmed = userName.trim();
    if (trimmed.isEmpty) {
      return '?';
    }
    return trimmed[0].toUpperCase();
  }
}
