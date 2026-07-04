import 'package:cloud_firestore/cloud_firestore.dart';

enum RegistrationStatus { registered, scheduled, notified, called, done, absent }

class Registration {
  final String id;
  final String interviewId;
  final String candidateId;
  final Map<String, dynamic> formData;
  final String? panelId;
  final RegistrationStatus status;
  final DateTime createdAt;
  final DateTime? calledAt;

  // Scheduling fields
  final int? slotNumber;
  final DateTime? scheduledTime;

  // Denormalized display fields
  final String? candidateName;
  final String? candidateEmail;
  final String? rollNumber;

  Registration({
    required this.id,
    required this.interviewId,
    required this.candidateId,
    required this.formData,
    this.panelId,
    this.status = RegistrationStatus.registered,
    required this.createdAt,
    this.calledAt,
    this.slotNumber,
    this.scheduledTime,
    this.candidateName,
    this.candidateEmail,
    this.rollNumber,
  });

  factory Registration.fromFirestore(Map<String, dynamic> data, String id) {
    return Registration(
      id: id,
      interviewId: data['interviewId'] ?? '',
      candidateId: data['candidateId'] ?? '',
      formData: data['formData'] as Map<String, dynamic>? ?? {},
      panelId: data['panelId'],
      status: _parseStatus(data['status']),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      calledAt: (data['calledAt'] as Timestamp?)?.toDate(),
      slotNumber: data['slotNumber'] as int?,
      scheduledTime:
          (data['scheduledTime'] as Timestamp?)?.toDate(),
      candidateName: data['candidateName'],
      candidateEmail: data['candidateEmail'],
      rollNumber: data['rollNumber'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'interviewId': interviewId,
      'candidateId': candidateId,
      'formData': formData,
      'panelId': panelId,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'calledAt': calledAt != null ? Timestamp.fromDate(calledAt!) : null,
      'slotNumber': slotNumber,
      'scheduledTime': scheduledTime != null
          ? Timestamp.fromDate(scheduledTime!)
          : null,
      'candidateName': candidateName,
      'candidateEmail': candidateEmail,
      'rollNumber': rollNumber,
    };
  }

  static RegistrationStatus _parseStatus(dynamic status) {
    return RegistrationStatus.values.firstWhere(
      (e) => e.name == status,
      orElse: () => RegistrationStatus.registered,
    );
  }

  Registration copyWith({
    String? panelId,
    RegistrationStatus? status,
    DateTime? calledAt,
    int? slotNumber,
    DateTime? scheduledTime,
    String? candidateName,
    String? candidateEmail,
    String? rollNumber,
  }) {
    return Registration(
      id: id,
      interviewId: interviewId,
      candidateId: candidateId,
      formData: formData,
      panelId: panelId ?? this.panelId,
      status: status ?? this.status,
      createdAt: createdAt,
      calledAt: calledAt ?? this.calledAt,
      slotNumber: slotNumber ?? this.slotNumber,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      candidateName: candidateName ?? this.candidateName,
      candidateEmail: candidateEmail ?? this.candidateEmail,
      rollNumber: rollNumber ?? this.rollNumber,
    );
  }
}
