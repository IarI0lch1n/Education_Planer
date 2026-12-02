class Assignment {
  final int id;
  final int courseId;

  final String title;
  final String description;
  final String deadline;
  final String status;
  final String priority;

  final String? completedAt;

  const Assignment({
    required this.id,
    required this.courseId,
    required this.title,
    required this.deadline,
    required this.status,
    required this.priority,
    this.description = '',
    this.completedAt,
  });

  factory Assignment.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'];

    String status;

    if (rawStatus is String) {
      status = rawStatus;
    } else {
      final assignedCount = json['assignedCount'];

      final completedCount = json['completedCount'];

      if (assignedCount is int &&
          completedCount is int &&
          assignedCount > 0 &&
          completedCount == assignedCount) {
        status = 'Completed';
      } else {
        status = 'New';
      }
    }

    return Assignment(
      id: json['id'] as int,
      courseId: json['courseId'] as int,
      title: json['title'] as String,
      description: (json['description'] ?? '') as String,
      deadline: json['deadline'] as String,
      status: status,
      priority: json['priority'] as String,
      completedAt: json['completedAt'] as String?,
    );
  }

  bool get isCompleted {
    return status == 'Completed';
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
    String? title,
    String? description,
    String? deadline,
    String? status,
    String? priority,
    String? completedAt,
  }) {
    return Assignment(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      description: description ?? this.description,
      deadline: deadline ?? this.deadline,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}
