class AssignmentRecipient {
  final int studentId;
  final String fullName;
  final String email;
  final String? groupName;

  final String status;
  final String? completedAt;

  const AssignmentRecipient({
    required this.studentId,
    required this.fullName,
    required this.email,
    required this.groupName,
    required this.status,
    required this.completedAt,
  });

  factory AssignmentRecipient.fromJson(Map<String, dynamic> json) {
    final student = json['student'] as Map<String, dynamic>;

    final group = student['group'];

    return AssignmentRecipient(
      studentId: student['id'] as int,
      fullName: student['fullName'] as String,
      email: student['email'] as String,
      groupName: group is Map<String, dynamic>
          ? group['name'] as String?
          : null,
      status: (json['status'] ?? 'assigned') as String,
      completedAt: json['completedAt'] as String?,
    );
  }

  bool get isCompleted => status == 'completed';
}

class Assignment {
  final int id;
  final int courseId;

  final int? teacherId;

  final String title;
  final String description;
  final String deadline;
  final String status;
  final String priority;

  final String? completedAt;

  final int? assignedCount;
  final int? completedCount;

  final List<AssignmentRecipient> recipients;

  const Assignment({
    required this.id,
    required this.courseId,
    required this.title,
    required this.deadline,
    required this.status,
    required this.priority,
    this.teacherId,
    this.description = '',
    this.completedAt,
    this.assignedCount,
    this.completedCount,
    this.recipients = const [],
  });

  factory Assignment.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'];

    final assignedCount = json['assignedCount'] as int?;

    final completedCount = json['completedCount'] as int?;

    String status;

    if (rawStatus is String) {
      status = rawStatus;
    } else if (assignedCount != null &&
        completedCount != null &&
        assignedCount > 0 &&
        assignedCount == completedCount) {
      status = 'Completed';
    } else {
      status = 'New';
    }

    final rawRecipients = json['recipients'];

    return Assignment(
      id: json['id'] as int,
      courseId: json['courseId'] as int,
      teacherId: json['teacherId'] as int?,
      title: json['title'] as String,
      description: (json['description'] ?? '') as String,
      deadline: json['deadline'] as String,
      status: status,
      priority: json['priority'] as String,
      completedAt: json['completedAt'] as String?,
      assignedCount: assignedCount,
      completedCount: completedCount,
      recipients: rawRecipients is List<dynamic>
          ? rawRecipients
                .whereType<Map<String, dynamic>>()
                .map(AssignmentRecipient.fromJson)
                .toList()
          : const [],
    );
  }

  bool get isCompleted => status == 'Completed';

  bool get isTeacherAssignment => assignedCount != null;

  int get recipientCount => assignedCount ?? recipients.length;

  int get recipientCompletedCount =>
      completedCount ??
      recipients.where((recipient) => recipient.isCompleted).length;

  int get recipientRemainingCount => recipientCount - recipientCompletedCount;

  double get completionProgress {
    if (recipientCount <= 0) {
      return 0;
    }

    return recipientCompletedCount / recipientCount;
  }

  Map<String, dynamic> toJson() {
    return {
      'courseId': courseId,
      'title': title,
      'deadline': deadline,
      'status': status,
      'priority': priority,
    };
  }

  Assignment copyWith({
    int? id,
    int? courseId,
    int? teacherId,
    String? title,
    String? description,
    String? deadline,
    String? status,
    String? priority,
    String? completedAt,
    int? assignedCount,
    int? completedCount,
    List<AssignmentRecipient>? recipients,
  }) {
    return Assignment(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      teacherId: teacherId ?? this.teacherId,
      title: title ?? this.title,
      description: description ?? this.description,
      deadline: deadline ?? this.deadline,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      completedAt: completedAt ?? this.completedAt,
      assignedCount: assignedCount ?? this.assignedCount,
      completedCount: completedCount ?? this.completedCount,
      recipients: recipients ?? this.recipients,
    );
  }
}

class TeacherAssignmentDraft {
  final int courseId;

  final String title;
  final String description;
  final String deadline;
  final String priority;

  final int? groupId;

  final List<int> studentIds;

  const TeacherAssignmentDraft({
    required this.courseId,
    required this.title,
    required this.description,
    required this.deadline,
    required this.priority,
    this.groupId,
    this.studentIds = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'courseId': courseId,
      'title': title,
      'description': description,
      'deadline': deadline,
      'priority': priority,

      if (groupId != null) 'groupId': groupId,

      if (studentIds.isNotEmpty) 'studentIds': studentIds,
    };
  }
}
