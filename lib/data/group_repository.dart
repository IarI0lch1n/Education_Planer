import '../domain/academic_group.dart';
import 'result.dart';

abstract class GroupRepository {
  Future<Result<List<AcademicGroup>>> fetchGroups();

  Future<Result<AcademicGroup>> fetchGroupById(int id);
}
