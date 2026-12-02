import '../domain/student.dart';
import 'result.dart';

abstract class StudentRepository {
  Future<Result<List<Student>>> fetchStudents({int? groupId, String? search});

  Future<Result<Student>> fetchStudentById(int id);
}
