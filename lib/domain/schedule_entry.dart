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

class ScheduleEntry {
  final int id;
  final int courseId;

  final ScheduleCourse? course;
  final ScheduleTeacher? teacher;
  final AcademicGroup? group;

  final String weekday;
  final String startTime;
  final String endTime;
  final String room;
  final String weekType;

  const ScheduleEntry({
    required this.id,
    required this.courseId,
    required this.course,
    required this.teacher,
    required this.group,
    required this.weekday,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.weekType,
  });

  factory ScheduleEntry.fromJson(Map<String, dynamic> json) {
    final courseJson = json['course'];

    final teacherJson = json['teacher'];

    final groupJson = json['group'];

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
      weekday: json['weekday'] as String,
      startTime: json['startTime'] as String,
      endTime: json['endTime'] as String,
      room: json['room'] as String,
      weekType: json['weekType'] as String,
    );
  }
}
