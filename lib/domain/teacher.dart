class Teacher {
  final int id;
  final String fullName;
  final String email;
  final String faculty;
  final String department;

  const Teacher({
    required this.id,
    required this.fullName,
    required this.email,
    required this.faculty,
    required this.department,
  });

  factory Teacher.fromJson(Map<String, dynamic> json) {
    return Teacher(
      id: json['id'] as int,
      fullName: (json['fullName'] ?? json['name']) as String,
      email: json['email'] as String,
      faculty: (json['faculty'] ?? '') as String,
      department: (json['department'] ?? '') as String,
    );
  }
}
