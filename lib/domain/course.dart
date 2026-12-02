import 'academic_group.dart';

class Course {
  final int id;
  final String name;
  final String code;

  final int? teacherId;
  final String teacher;

  final String room;
  final String weekday;
  final String startTime;

  final List<AcademicGroup> groups;

  const Course({
    required this.id,
    required this.name,
    required this.teacher,
    required this.room,
    required this.weekday,
    required this.startTime,
    this.code = '',
    this.teacherId,
    this.groups = const [],
  });

  factory Course.fromJson(Map<String, dynamic> json) {
    final rawGroups = json['groups'];

    return Course(
      id: json['id'] as int,
      name: json['name'] as String,
      code: (json['code'] ?? '') as String,
      teacherId: json['teacherId'] as int?,
      teacher: (json['teacher'] ?? '') as String,
      room: (json['room'] ?? '') as String,
      weekday: (json['weekday'] ?? '') as String,
      startTime: (json['startTime'] ?? '') as String,
      groups: rawGroups is List<dynamic>
          ? rawGroups
                .whereType<Map<String, dynamic>>()
                .map(AcademicGroup.fromJson)
                .toList()
          : const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'teacher': teacher,
      'room': room,
      'weekday': weekday,
      'startTime': startTime,
    };
  }
}
