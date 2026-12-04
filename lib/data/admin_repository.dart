import '../domain/academic_group.dart';
import '../domain/course.dart';
import '../domain/schedule_change.dart';
import '../domain/schedule_entry.dart';
import '../domain/student.dart';
import '../domain/teacher.dart';
import 'result.dart';

abstract class AdminRepository {
  Future<Result<List<Student>>> fetchStudents();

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

  Future<Result<void>> deleteStudent(int id);

  Future<Result<List<Teacher>>> fetchTeachers();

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

  Future<Result<void>> deleteTeacher(int id);

  Future<Result<List<AcademicGroup>>> fetchGroups();

  Future<Result<AcademicGroup>> createGroup({
    required String name,
    required String faculty,
    required String department,
    required int studyYear,
    required int admissionYear,
  });

  Future<Result<AcademicGroup>> updateGroup({
    required int id,
    required String name,
    required String faculty,
    required String department,
    required int studyYear,
    required int admissionYear,
  });

  Future<Result<void>> deleteGroup(int id);

  // =======================================================
  // COURSES
  // =======================================================

  Future<Result<List<Course>>> fetchCourses();

  Future<Result<Course>> createCourse({
    required String name,
    required String code,
    required int teacherId,
    required List<int> groupIds,
  });

  Future<Result<Course>> updateCourse({
    required int id,
    required String name,
    required String code,
    required int teacherId,
    required List<int> groupIds,
  });

  Future<Result<void>> deleteCourse(int id);

  // =======================================================
  // SCHEDULE
  // =======================================================

  Future<Result<List<ScheduleEntry>>> fetchSchedule();

  Future<Result<ScheduleEntry>> createScheduleEntry({
    required int courseId,
    required int teacherId,
    required List<int> groupIds,
    required String sessionType,
    required String weekday,
    required String startTime,
    required String endTime,
    required String room,
    required String weekType,
  });

  Future<Result<ScheduleEntry>> updateScheduleEntry({
    required int id,
    required int courseId,
    required int teacherId,
    required List<int> groupIds,
    required String sessionType,
    required String weekday,
    required String startTime,
    required String endTime,
    required String room,
    required String weekType,
  });

  Future<Result<void>> deleteScheduleEntry(int id);

  // =======================================================
  // REPLACEMENTS
  // =======================================================

  Future<Result<List<ScheduleReplacement>>> fetchReplacements();

  Future<Result<ScheduleReplacement>> createReplacement({
    required int scheduleEntryId,
    required DateTime date,
    required int courseId,
    required int teacherId,
    required String sessionType,
    required String startTime,
    required String endTime,
    required String room,
    required String reason,
  });

  Future<Result<ScheduleReplacement>> updateReplacement({
    required int id,
    required int scheduleEntryId,
    required DateTime date,
    required int courseId,
    required int teacherId,
    required String sessionType,
    required String startTime,
    required String endTime,
    required String room,
    required String reason,
  });

  Future<Result<void>> deleteReplacement(int id);

  // =======================================================
  // SWAPS
  // =======================================================

  Future<Result<List<ScheduleSwap>>> fetchSwaps();

  Future<Result<ScheduleSwap>> createSwap({
    required int firstScheduleEntryId,
    required DateTime firstDate,
    required int secondScheduleEntryId,
    required DateTime secondDate,
    required String reason,
  });

  Future<Result<ScheduleSwap>> updateSwap({
    required String id,
    required int firstScheduleEntryId,
    required DateTime firstDate,
    required int secondScheduleEntryId,
    required DateTime secondDate,
    required String reason,
  });

  Future<Result<void>> deleteSwap(String id);
}
