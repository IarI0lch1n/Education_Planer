import 'package:flutter/foundation.dart';

import '../data/admin_repository.dart';
import '../data/result.dart';
import '../domain/academic_group.dart';
import '../domain/course.dart';
import '../domain/schedule_change.dart';
import '../domain/schedule_entry.dart';
import '../domain/student.dart';
import '../domain/teacher.dart';

class AdminModel extends ChangeNotifier {
  AdminModel(this._repository);

  final AdminRepository _repository;

  bool _isLoading = false;
  bool _academicLoading = false;

  String? _error;

  List<Student> _students = const [];
  List<Teacher> _teachers = const [];
  List<AcademicGroup> _groups = const [];

  List<Course> _courses = const [];
  List<ScheduleEntry> _schedule = const [];

  List<ScheduleReplacement> _replacements = const [];

  List<ScheduleSwap> _swaps = const [];

  bool get isLoading => _isLoading;

  bool get academicLoading => _academicLoading;

  String? get error => _error;

  List<Student> get students => List.unmodifiable(_students);

  List<Teacher> get teachers => List.unmodifiable(_teachers);

  List<AcademicGroup> get groups => List.unmodifiable(_groups);

  List<Course> get courses => List.unmodifiable(_courses);

  List<ScheduleEntry> get schedule => List.unmodifiable(_schedule);

  List<ScheduleReplacement> get replacements =>
      List.unmodifiable(_replacements);

  List<ScheduleSwap> get swaps => List.unmodifiable(_swaps);

  Future<void> loadAll() async {
    _isLoading = true;
    _error = null;

    notifyListeners();

    final groupResult = await _repository.fetchGroups();

    switch (groupResult) {
      case Ok<List<AcademicGroup>>(value: final value):
        _groups = value;

      case Err<List<AcademicGroup>>(message: final message):
        _finishWithError(message);
        return;
    }

    final studentResult = await _repository.fetchStudents();

    switch (studentResult) {
      case Ok<List<Student>>(value: final value):
        _students = value;

      case Err<List<Student>>(message: final message):
        _finishWithError(message);
        return;
    }

    final teacherResult = await _repository.fetchTeachers();

    switch (teacherResult) {
      case Ok<List<Teacher>>(value: final value):
        _teachers = value;

      case Err<List<Teacher>>(message: final message):
        _finishWithError(message);
        return;
    }

    _sortPeople();

    final academicError = await _loadAcademicData();

    if (academicError != null) {
      _finishWithError(academicError);
      return;
    }

    _isLoading = false;
    _error = null;

    notifyListeners();
  }

  Future<void> loadAcademic() async {
    _academicLoading = true;
    _error = null;

    notifyListeners();

    final error = await _loadAcademicData();

    _academicLoading = false;

    if (error != null) {
      _error = error;
    }

    notifyListeners();
  }

  Future<String?> _loadAcademicData() async {
    final courseResult = await _repository.fetchCourses();

    switch (courseResult) {
      case Ok<List<Course>>(value: final value):
        _courses = value;

      case Err<List<Course>>(message: final message):
        return message;
    }

    final scheduleResult = await _repository.fetchSchedule();

    switch (scheduleResult) {
      case Ok<List<ScheduleEntry>>(value: final value):
        _schedule = value;

      case Err<List<ScheduleEntry>>(message: final message):
        return message;
    }

    final replacementResult = await _repository.fetchReplacements();

    switch (replacementResult) {
      case Ok<List<ScheduleReplacement>>(value: final value):
        _replacements = value;

      case Err<List<ScheduleReplacement>>(message: final message):
        return message;
    }

    final swapResult = await _repository.fetchSwaps();

    switch (swapResult) {
      case Ok<List<ScheduleSwap>>(value: final value):
        _swaps = value;

      case Err<List<ScheduleSwap>>(message: final message):
        return message;
    }

    _sortAcademic();

    return null;
  }

  // =======================================================
  // STUDENTS
  // =======================================================

  Future<String?> createStudent({
    required String fullName,
    required String email,
    required String password,
    required int groupId,
    required int admissionYear,
  }) async {
    final result = await _repository.createStudent(
      fullName: fullName,
      email: email,
      password: password,
      groupId: groupId,
      admissionYear: admissionYear,
    );

    switch (result) {
      case Ok<Student>(value: final value):
        _students = [..._students, value];

        _sortPeople();

        notifyListeners();

        return null;

      case Err<Student>(message: final message):
        return message;
    }
  }

  Future<String?> updateStudent({
    required int id,
    required String fullName,
    required String email,
    required int groupId,
    required int admissionYear,
    String? password,
  }) async {
    final result = await _repository.updateStudent(
      id: id,
      fullName: fullName,
      email: email,
      groupId: groupId,
      admissionYear: admissionYear,
      password: password,
    );

    switch (result) {
      case Ok<Student>(value: final value):
        final index = _students.indexWhere((student) => student.id == id);

        if (index != -1) {
          final items = [..._students];

          items[index] = value;

          _students = items;

          _sortPeople();

          notifyListeners();
        }

        return null;

      case Err<Student>(message: final message):
        return message;
    }
  }

  Future<String?> deleteStudent(int id) async {
    final result = await _repository.deleteStudent(id);

    switch (result) {
      case Ok<void>():
        _students = _students.where((student) => student.id != id).toList();

        notifyListeners();

        return null;

      case Err<void>(message: final message):
        return message;
    }
  }

  // =======================================================
  // TEACHERS
  // =======================================================

  Future<String?> createTeacher({
    required String fullName,
    required String email,
    required String password,
    required String faculty,
    required String department,
  }) async {
    final result = await _repository.createTeacher(
      fullName: fullName,
      email: email,
      password: password,
      faculty: faculty,
      department: department,
    );

    switch (result) {
      case Ok<Teacher>(value: final value):
        _teachers = [..._teachers, value];

        _sortPeople();

        notifyListeners();

        return null;

      case Err<Teacher>(message: final message):
        return message;
    }
  }

  Future<String?> updateTeacher({
    required int id,
    required String fullName,
    required String email,
    required String faculty,
    required String department,
    String? password,
  }) async {
    final result = await _repository.updateTeacher(
      id: id,
      fullName: fullName,
      email: email,
      faculty: faculty,
      department: department,
      password: password,
    );

    switch (result) {
      case Ok<Teacher>(value: final value):
        final index = _teachers.indexWhere((teacher) => teacher.id == id);

        if (index != -1) {
          final items = [..._teachers];

          items[index] = value;

          _teachers = items;

          _sortPeople();

          notifyListeners();
        }

        return null;

      case Err<Teacher>(message: final message):
        return message;
    }
  }

  Future<String?> deleteTeacher(int id) async {
    final result = await _repository.deleteTeacher(id);

    switch (result) {
      case Ok<void>():
        _teachers = _teachers.where((teacher) => teacher.id != id).toList();

        notifyListeners();

        return null;

      case Err<void>(message: final message):
        return message;
    }
  }

  // =======================================================
  // GROUPS
  // =======================================================

  Future<String?> createGroup({
    required String name,
    required String faculty,
    required String department,
    required int studyYear,
    required int admissionYear,
  }) async {
    final result = await _repository.createGroup(
      name: name,
      faculty: faculty,
      department: department,
      studyYear: studyYear,
      admissionYear: admissionYear,
    );

    switch (result) {
      case Ok<AcademicGroup>(value: final value):
        _groups = [..._groups, value];

        _sortPeople();

        notifyListeners();

        return null;

      case Err<AcademicGroup>(message: final message):
        return message;
    }
  }

  Future<String?> updateGroup({
    required int id,
    required String name,
    required String faculty,
    required String department,
    required int studyYear,
    required int admissionYear,
  }) async {
    final result = await _repository.updateGroup(
      id: id,
      name: name,
      faculty: faculty,
      department: department,
      studyYear: studyYear,
      admissionYear: admissionYear,
    );

    switch (result) {
      case Ok<AcademicGroup>(value: final value):
        final index = _groups.indexWhere((group) => group.id == id);

        if (index != -1) {
          final items = [..._groups];

          items[index] = value;

          _groups = items;

          _sortPeople();

          notifyListeners();
        }

        return null;

      case Err<AcademicGroup>(message: final message):
        return message;
    }
  }

  Future<String?> deleteGroup(int id) async {
    final result = await _repository.deleteGroup(id);

    switch (result) {
      case Ok<void>():
        _groups = _groups.where((group) => group.id != id).toList();

        notifyListeners();

        return null;

      case Err<void>(message: final message):
        return message;
    }
  }

  // =======================================================
  // COURSES
  // =======================================================

  Future<String?> createCourse({
    required String name,
    required String code,
    required int teacherId,
    required List<int> groupIds,
  }) async {
    final result = await _repository.createCourse(
      name: name,
      code: code,
      teacherId: teacherId,
      groupIds: groupIds,
    );

    switch (result) {
      case Ok<Course>():
        await loadAcademic();
        return _error;

      case Err<Course>(message: final message):
        return message;
    }
  }

  Future<String?> updateCourse({
    required int id,
    required String name,
    required String code,
    required int teacherId,
    required List<int> groupIds,
  }) async {
    final result = await _repository.updateCourse(
      id: id,
      name: name,
      code: code,
      teacherId: teacherId,
      groupIds: groupIds,
    );

    switch (result) {
      case Ok<Course>():
        await loadAcademic();
        return _error;

      case Err<Course>(message: final message):
        return message;
    }
  }

  Future<String?> deleteCourse(int id) async {
    final result = await _repository.deleteCourse(id);

    switch (result) {
      case Ok<void>():
        await loadAcademic();
        return _error;

      case Err<void>(message: final message):
        return message;
    }
  }

  // =======================================================
  // SCHEDULE
  // =======================================================

  Future<String?> createScheduleEntry({
    required int courseId,
    required int teacherId,
    required List<int> groupIds,
    required String sessionType,
    required String weekday,
    required String startTime,
    required String endTime,
    required String room,
    required String weekType,
  }) async {
    final result = await _repository.createScheduleEntry(
      courseId: courseId,
      teacherId: teacherId,
      groupIds: groupIds,
      sessionType: sessionType,
      weekday: weekday,
      startTime: startTime,
      endTime: endTime,
      room: room,
      weekType: weekType,
    );

    switch (result) {
      case Ok<ScheduleEntry>():
        await loadAcademic();
        return _error;

      case Err<ScheduleEntry>(message: final message):
        return message;
    }
  }

  Future<String?> updateScheduleEntry({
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
  }) async {
    final result = await _repository.updateScheduleEntry(
      id: id,
      courseId: courseId,
      teacherId: teacherId,
      groupIds: groupIds,
      sessionType: sessionType,
      weekday: weekday,
      startTime: startTime,
      endTime: endTime,
      room: room,
      weekType: weekType,
    );

    switch (result) {
      case Ok<ScheduleEntry>():
        await loadAcademic();
        return _error;

      case Err<ScheduleEntry>(message: final message):
        return message;
    }
  }

  Future<String?> deleteScheduleEntry(int id) async {
    final result = await _repository.deleteScheduleEntry(id);

    switch (result) {
      case Ok<void>():
        await loadAcademic();
        return _error;

      case Err<void>(message: final message):
        return message;
    }
  }

  // =======================================================
  // REPLACEMENTS
  // =======================================================

  Future<String?> createReplacement({
    required int scheduleEntryId,
    required DateTime date,
    required int courseId,
    required int teacherId,
    required String sessionType,
    required String startTime,
    required String endTime,
    required String room,
    required String reason,
  }) async {
    final result = await _repository.createReplacement(
      scheduleEntryId: scheduleEntryId,
      date: date,
      courseId: courseId,
      teacherId: teacherId,
      sessionType: sessionType,
      startTime: startTime,
      endTime: endTime,
      room: room,
      reason: reason,
    );

    switch (result) {
      case Ok<ScheduleReplacement>():
        await loadAcademic();
        return _error;

      case Err<ScheduleReplacement>(message: final message):
        return message;
    }
  }

  Future<String?> updateReplacement({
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
  }) async {
    final result = await _repository.updateReplacement(
      id: id,
      scheduleEntryId: scheduleEntryId,
      date: date,
      courseId: courseId,
      teacherId: teacherId,
      sessionType: sessionType,
      startTime: startTime,
      endTime: endTime,
      room: room,
      reason: reason,
    );

    switch (result) {
      case Ok<ScheduleReplacement>():
        await loadAcademic();
        return _error;

      case Err<ScheduleReplacement>(message: final message):
        return message;
    }
  }

  Future<String?> deleteReplacement(int id) async {
    final result = await _repository.deleteReplacement(id);

    switch (result) {
      case Ok<void>():
        await loadAcademic();
        return _error;

      case Err<void>(message: final message):
        return message;
    }
  }

  // =======================================================
  // SWAPS
  // =======================================================

  Future<String?> createSwap({
    required int firstScheduleEntryId,
    required DateTime firstDate,
    required int secondScheduleEntryId,
    required DateTime secondDate,
    required String reason,
  }) async {
    final result = await _repository.createSwap(
      firstScheduleEntryId: firstScheduleEntryId,
      firstDate: firstDate,
      secondScheduleEntryId: secondScheduleEntryId,
      secondDate: secondDate,
      reason: reason,
    );

    switch (result) {
      case Ok<ScheduleSwap>():
        await loadAcademic();
        return _error;

      case Err<ScheduleSwap>(message: final message):
        return message;
    }
  }

  Future<String?> updateSwap({
    required String id,
    required int firstScheduleEntryId,
    required DateTime firstDate,
    required int secondScheduleEntryId,
    required DateTime secondDate,
    required String reason,
  }) async {
    final result = await _repository.updateSwap(
      id: id,
      firstScheduleEntryId: firstScheduleEntryId,
      firstDate: firstDate,
      secondScheduleEntryId: secondScheduleEntryId,
      secondDate: secondDate,
      reason: reason,
    );

    switch (result) {
      case Ok<ScheduleSwap>():
        await loadAcademic();
        return _error;

      case Err<ScheduleSwap>(message: final message):
        return message;
    }
  }

  Future<String?> deleteSwap(String id) async {
    final result = await _repository.deleteSwap(id);

    switch (result) {
      case Ok<void>():
        await loadAcademic();
        return _error;

      case Err<void>(message: final message):
        return message;
    }
  }

  // =======================================================
  // COMMON
  // =======================================================

  void clear() {
    _students = const [];
    _teachers = const [];
    _groups = const [];

    _courses = const [];
    _schedule = const [];
    _replacements = const [];
    _swaps = const [];

    _error = null;
    _isLoading = false;
    _academicLoading = false;

    notifyListeners();
  }

  void _finishWithError(String message) {
    _isLoading = false;
    _error = message;

    notifyListeners();
  }

  void _sortPeople() {
    _students = [..._students]
      ..sort(
        (a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
      );

    _teachers = [..._teachers]
      ..sort(
        (a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
      );

    _groups = [..._groups]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  void _sortAcademic() {
    _courses = [..._courses]
      ..sort((a, b) => a.code.toLowerCase().compareTo(b.code.toLowerCase()));

    const weekdayOrder = {
      'Monday': 1,
      'Tuesday': 2,
      'Wednesday': 3,
      'Thursday': 4,
      'Friday': 5,
      'Saturday': 6,
      'Sunday': 7,
    };

    _schedule = [..._schedule]
      ..sort((a, b) {
        final day = (weekdayOrder[a.weekday] ?? 99).compareTo(
          weekdayOrder[b.weekday] ?? 99,
        );

        if (day != 0) {
          return day;
        }

        return a.startTime.compareTo(b.startTime);
      });

    _replacements = [..._replacements]
      ..sort((a, b) => a.date.compareTo(b.date));
  }
}
