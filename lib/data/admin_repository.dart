import '../domain/academic_group.dart';
import '../domain/student.dart';
import '../domain/teacher.dart';
import 'result.dart';

abstract class AdminRepository {
  Future<Result<List<Student>>>
      fetchStudents();

  Future<Result<List<Teacher>>>
      fetchTeachers();

  Future<Result<List<AcademicGroup>>>
      fetchGroups();

  Future<Result<Student>> createStudent({
    required String fullName,
    required String email,
    required String password,
    required int groupId,
    required int admissionYear,
  });

  Future<Result<Student>> updateStudent({
    required int id,
    required String fullName,
    required String email,
    required int groupId,
    required int admissionYear,
    String? password,
  });

  Future<Result<void>> deleteStudent(
    int id,
  );

  Future<Result<Teacher>> createTeacher({
    required String fullName,
    required String email,
    required String password,
    required String faculty,
    required String department,
  });

  Future<Result<Teacher>> updateTeacher({
    required int id,
    required String fullName,
    required String email,
    required String faculty,
    required String department,
    String? password,
  });

  Future<Result<void>> deleteTeacher(
    int id,
  );

  Future<Result<AcademicGroup>>
      createGroup({
    required String name,
    required String faculty,
    required String department,
    required int studyYear,
    required int admissionYear,
  });

  Future<Result<AcademicGroup>>
      updateGroup({
    required int id,
    required String name,
    required String faculty,
    required String department,
    required int studyYear,
    required int admissionYear,
  });

  Future<Result<void>> deleteGroup(
    int id,
  );
}