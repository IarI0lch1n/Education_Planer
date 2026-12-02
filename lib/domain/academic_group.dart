class AcademicGroup {
  final int id;
  final String name;
  final String faculty;
  final String department;

  final int studyYear;
  final int? admissionYear;

  const AcademicGroup({
    required this.id,
    required this.name,
    required this.faculty,
    required this.department,
    required this.studyYear,
    required this.admissionYear,
  });

  factory AcademicGroup.fromJson(Map<String, dynamic> json) {
    return AcademicGroup(
      id: json['id'] as int,
      name: json['name'] as String,
      faculty: json['faculty'] as String,
      department: json['department'] as String,
      studyYear: json['studyYear'] as int,
      admissionYear: json['admissionYear'] as int?,
    );
  }
}
