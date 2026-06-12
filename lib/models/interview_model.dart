import 'package:cloud_firestore/cloud_firestore.dart';

class Interview {
  final String id;
  final String eventId;
  final String clubId;
  final DateTime deadline;
  final List<InterviewFormField> formFields;
  final List<Panel> panels;

  // Registration config
  final String registrationType; // 'inApp' | 'googleForm'
  final String? googleFormUrl;

  // Scheduling config
  final int slotDurationMinutes;
  final int breakDurationMinutes;
  final int breakAfterEveryNSlots;
  final DateTime? interviewStartTime;

  // Lifecycle
  final String status; // 'registration' | 'scheduled' | 'live' | 'completed'

  // Live interview state
  final String? currentCandidateId;
  final String? currentCandidateName;
  final String? currentPanelId;

  Interview({
    required this.id,
    required this.eventId,
    required this.clubId,
    required this.deadline,
    required this.formFields,
    required this.panels,
    this.registrationType = 'inApp',
    this.googleFormUrl,
    this.slotDurationMinutes = 10,
    this.breakDurationMinutes = 5,
    this.breakAfterEveryNSlots = 5,
    this.interviewStartTime,
    this.status = 'registration',
    this.currentCandidateId,
    this.currentCandidateName,
    this.currentPanelId,
  });

  factory Interview.fromFirestore(Map<String, dynamic> data, String id) {
    return Interview(
      id: id,
      eventId: data['eventId'] ?? '',
      clubId: data['clubId'] ?? '',
      deadline: (data['deadline'] as Timestamp?)?.toDate() ?? DateTime.now(),
      formFields: (data['formFields'] as List? ?? [])
          .map((f) => InterviewFormField.fromMap(f as Map<String, dynamic>))
          .toList(),
      panels: (data['panels'] as List? ?? [])
          .map((p) => Panel.fromMap(p as Map<String, dynamic>))
          .toList(),
      registrationType: data['registrationType'] ?? 'inApp',
      googleFormUrl: data['googleFormUrl'],
      slotDurationMinutes: data['slotDurationMinutes'] ?? 10,
      breakDurationMinutes: data['breakDurationMinutes'] ?? 5,
      breakAfterEveryNSlots: data['breakAfterEveryNSlots'] ?? 5,
      interviewStartTime:
          (data['interviewStartTime'] as Timestamp?)?.toDate(),
      status: data['status'] ?? 'registration',
      currentCandidateId: data['currentCandidateId'],
      currentCandidateName: data['currentCandidateName'],
      currentPanelId: data['currentPanelId'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'eventId': eventId,
      'clubId': clubId,
      'deadline': Timestamp.fromDate(deadline),
      'formFields': formFields.map((f) => f.toMap()).toList(),
      'panels': panels.map((p) => p.toMap()).toList(),
      'registrationType': registrationType,
      'googleFormUrl': googleFormUrl,
      'slotDurationMinutes': slotDurationMinutes,
      'breakDurationMinutes': breakDurationMinutes,
      'breakAfterEveryNSlots': breakAfterEveryNSlots,
      if (interviewStartTime != null)
        'interviewStartTime': Timestamp.fromDate(interviewStartTime!),
      'status': status,
      'currentCandidateId': currentCandidateId,
      'currentCandidateName': currentCandidateName,
      'currentPanelId': currentPanelId,
    };
  }

  Interview copyWith({
    String? id,
    String? eventId,
    String? clubId,
    DateTime? deadline,
    List<InterviewFormField>? formFields,
    List<Panel>? panels,
    String? registrationType,
    String? googleFormUrl,
    int? slotDurationMinutes,
    int? breakDurationMinutes,
    int? breakAfterEveryNSlots,
    DateTime? interviewStartTime,
    String? status,
    String? currentCandidateId,
    String? currentCandidateName,
    String? currentPanelId,
  }) {
    return Interview(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      clubId: clubId ?? this.clubId,
      deadline: deadline ?? this.deadline,
      formFields: formFields ?? this.formFields,
      panels: panels ?? this.panels,
      registrationType: registrationType ?? this.registrationType,
      googleFormUrl: googleFormUrl ?? this.googleFormUrl,
      slotDurationMinutes: slotDurationMinutes ?? this.slotDurationMinutes,
      breakDurationMinutes: breakDurationMinutes ?? this.breakDurationMinutes,
      breakAfterEveryNSlots:
          breakAfterEveryNSlots ?? this.breakAfterEveryNSlots,
      interviewStartTime: interviewStartTime ?? this.interviewStartTime,
      status: status ?? this.status,
      currentCandidateId: currentCandidateId ?? this.currentCandidateId,
      currentCandidateName: currentCandidateName ?? this.currentCandidateName,
      currentPanelId: currentPanelId ?? this.currentPanelId,
    );
  }
}

class InterviewFormField {
  final String id;
  final String label;
  final String type; // "text" | "select" | "checkbox"
  final List<String>? options;
  final bool required;

  InterviewFormField({
    required this.id,
    required this.label,
    required this.type,
    this.options,
    this.required = false,
  });

  factory InterviewFormField.fromMap(Map<String, dynamic> data) {
    return InterviewFormField(
      id: data['id'] ?? '',
      label: data['label'] ?? '',
      type: data['type'] ?? 'text',
      options: (data['options'] as List?)?.map((e) => e.toString()).toList(),
      required: data['required'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'label': label,
      'type': type,
      if (options != null) 'options': options,
      'required': required,
    };
  }
}

class Panel {
  final String id;
  final String name;
  final String room;
  final List<String> panelistIds;

  Panel({
    required this.id,
    required this.name,
    required this.room,
    required this.panelistIds,
  });

  factory Panel.fromMap(Map<String, dynamic> data) {
    return Panel(
      id: data['id'] ?? '',
      name: data['name'] ?? '',
      room: data['room'] ?? '',
      panelistIds: (data['panelistIds'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'room': room,
      'panelistIds': panelistIds,
    };
  }
}
