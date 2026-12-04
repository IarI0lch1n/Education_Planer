import 'academic_group.dart';

enum UserRole {
  student,
  teacher,
  admin,
}

class AppUser {
  final int id;
  final String fullName;
  final String email;

  final UserRole role;

  final AcademicGroup? group;

  final String faculty;
  final String department;

  final int? admissionYear;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.group,
    required this.faculty,
    required this.department,
    required this.admissionYear,
  });

  factory AppUser.fromJson(
    Map<String, dynamic> json,
  ) {
    return AppUser(
      id: json['id'] as int,
      fullName:
          (json['fullName'] ??
              json['name']) as String,
      email:
          json['email'] as String,
      role: _roleFromJson(
        json['role'] as String,
      ),
      group: _groupFromJson(
        json['group'],
      ),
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

  bool get isStudent =>
      role == UserRole.student;

  bool get isTeacher =>
      role == UserRole.teacher;

  bool get isAdmin =>
      role == UserRole.admin;

  String get roleLabel {
    return switch (role) {
      UserRole.student =>
        'Student',
      UserRole.teacher =>
        'Teacher',
      UserRole.admin =>
        'Administrator',
    };
  }

  static UserRole _roleFromJson(
    String value,
  ) {
    return switch (value) {
      'student' =>
        UserRole.student,
      'teacher' =>
        UserRole.teacher,
      'admin' =>
        UserRole.admin,
      _ =>
        UserRole.student,
    };
  }

  static AcademicGroup?
      _groupFromJson(
    Object? value,
  ) {
    if (value
        is! Map<String, dynamic>) {
      return null;
    }

    return AcademicGroup.fromJson(
      value,
    );
  }
}   