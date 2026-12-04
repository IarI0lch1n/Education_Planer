import 'academic_group.dart';

class ScheduleCourse {
  final int id;
  final String name;
  final String code;

  const ScheduleCourse({
    required this.id,
    required this.name,
    required this.code,
  });

  factory ScheduleCourse.fromJson(Map<String, dynamic> json) {
    return ScheduleCourse(
      id: json['id'] as int,
      name: json['name'] as String,
      code: (json['code'] ?? '') as String,
    );
  }
}

class ScheduleTeacher {
  final int id;
  final String name;

  const ScheduleTeacher({required this.id, required this.name});

  factory ScheduleTeacher.fromJson(Map<String, dynamic> json) {
    return ScheduleTeacher(id: json['id'] as int, name: json['name'] as String);
  }
}

class ScheduleOriginal {
  final ScheduleCourse? course;
  final ScheduleTeacher? teacher;

  final List<AcademicGroup> groups;

  final String sessionType;

  final String startTime;
  final String endTime;
  final String room;

  const ScheduleOriginal({
    required this.course,
    required this.teacher,
    required this.groups,
    required this.sessionType,
    required this.startTime,
    required this.endTime,
    required this.room,
  });

  factory ScheduleOriginal.fromJson(Map<String, dynamic> json) {
    final courseJson = json['course'];
    final teacherJson = json['teacher'];

    final rawGroups = json['groups'];

    return ScheduleOriginal(
      course: courseJson is Map<String, dynamic>
          ? ScheduleCourse.fromJson(courseJson)
          : null,

      teacher: teacherJson is Map<String, dynamic>
          ? ScheduleTeacher.fromJson(teacherJson)
          : null,

      groups: rawGroups is List<dynamic>
          ? rawGroups
                .whereType<Map<String, dynamic>>()
                .map(AcademicGroup.fromJson)
                .toList()
          : const [],

      sessionType: (json['sessionType'] ?? 'lecture') as String,

      startTime: (json['startTime'] ?? '') as String,

      endTime: (json['endTime'] ?? '') as String,

      room: (json['room'] ?? '') as String,
    );
  }
}

class ScheduleEntry {
  final int id;
  final int courseId;

  final ScheduleCourse? course;
  final ScheduleTeacher? teacher;

  // Kept for compatibility.
  final AcademicGroup? group;

  // Final model.
  final List<AcademicGroup> groups;

  final String sessionType;

  final String weekday;
  final String startTime;
  final String endTime;
  final String room;
  final String weekType;

  final bool isReplacement;

  final int? replacementId;
  final String? replacementDate;
  final String replacementReason;
  final String? replacementKind;
  final String? swapId;

  final ScheduleOriginal? original;

  const ScheduleEntry({
    required this.id,
    required this.courseId,
    required this.course,
    required this.teacher,
    required this.group,
    required this.groups,
    required this.sessionType,
    required this.weekday,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.weekType,
    required this.isReplacement,
    required this.replacementId,
    required this.replacementDate,
    required this.replacementReason,
    required this.replacementKind,
    required this.swapId,
    required this.original,
  });

  factory ScheduleEntry.fromJson(Map<String, dynamic> json) {
    final courseJson = json['course'];
    final teacherJson = json['teacher'];
    final groupJson = json['group'];

    final rawGroups = json['groups'];

    final originalJson = json['original'];

    final parsedGroups = rawGroups is List<dynamic>
        ? rawGroups
              .whereType<Map<String, dynamic>>()
              .map(AcademicGroup.fromJson)
              .toList()
        : const <AcademicGroup>[];

    return ScheduleEntry(
      id: json['id'] as int,

      courseId: json['courseId'] as int,

      course: courseJson is Map<String, dynamic>
          ? ScheduleCourse.fromJson(courseJson)
          : null,

      teacher: teacherJson is Map<String, dynamic>
          ? ScheduleTeacher.fromJson(teacherJson)
          : null,

      group: groupJson is Map<String, dynamic>
          ? AcademicGroup.fromJson(groupJson)
          : null,

      groups: parsedGroups,

      sessionType: (json['sessionType'] ?? 'lecture') as String,

      weekday: json['weekday'] as String,

      startTime: json['startTime'] as String,

      endTime: json['endTime'] as String,

      room: json['room'] as String,

      weekType: json['weekType'] as String,

      isReplacement: (json['isReplacement'] ?? false) as bool,

      replacementId: json['replacementId'] as int?,

      replacementDate: json['replacementDate'] as String?,

      replacementReason: (json['replacementReason'] ?? '') as String,

      replacementKind: json['replacementKind'] as String?,

      swapId: json['swapId'] as String?,

      original: originalJson is Map<String, dynamic>
          ? ScheduleOriginal.fromJson(originalJson)
          : null,
    );
  }

  bool get isLecture => sessionType == 'lecture';

  bool get isSeminar => sessionType == 'seminar';

  bool get isLaboratory => sessionType == 'laboratory';

  String get sessionTypeLabel {
    switch (sessionType) {
      case 'seminar':
        return 'Seminar';

      case 'laboratory':
        return 'Laboratory';

      case 'lecture':
      default:
        return 'Lecture';
    }
  }

  String get groupsLabel {
    if (groups.isNotEmpty) {
      return groups.map((group) => group.name).join(', ');
    }

    return group?.name ?? '';
  }
}
