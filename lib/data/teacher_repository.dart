import '../domain/teacher.dart';
import 'result.dart';

abstract class TeacherRepository {
  Future<Result<List<Teacher>>> fetchTeachers({String? search});

  Future<Result<Teacher>> fetchTeacherById(int id);
}
