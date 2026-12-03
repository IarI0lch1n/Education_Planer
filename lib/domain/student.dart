import 'academic_group.dart';

class Student {
  final int id;
  final String fullName;
  final String email;

  final AcademicGroup? group;

  final String faculty;
  final String department;

  final int? admissionYear;

  const Student({
    required this.id,
    required this.fullName,
    required this.email,
    required this.group,
    required this.faculty,
    required this.department,
    required this.admissionYear,
  });

  factory Student.fromJson(
    Map<String, dynamic> json,
  ) {
    final groupJson =
        json['group'];

    return Student(
      id: json['id'] as int,
      fullName:
          (json['fullName'] ??
              json['name']) as String,
      email:
          json['email'] as String,
      group: groupJson
              is Map<String, dynamic>
          ? AcademicGroup.fromJson(
              groupJson,
            )
          : null,
      faculty:
          (json['faculty'] ?? '')
              as String,
      department:
          (json['department'] ?? '')
              as String,
      admissionYear:
          json['admissionYear']
              as int?,
    );
  }
}