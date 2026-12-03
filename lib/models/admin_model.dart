import 'package:flutter/foundation.dart';

import '../data/admin_repository.dart';
import '../data/result.dart';
import '../domain/academic_group.dart';
import '../domain/student.dart';
import '../domain/teacher.dart';

class AdminModel extends ChangeNotifier {
  AdminModel(this._repository);

  final AdminRepository _repository;

  bool _isLoading = false;

  String? _error;

  List<Student> _students = const [];

  List<Teacher> _teachers = const [];

  List<AcademicGroup> _groups = const [];

  bool get isLoading => _isLoading;

  String? get error => _error;

  List<Student> get students => List.unmodifiable(_students);

  List<Teacher> get teachers => List.unmodifiable(_teachers);

  List<AcademicGroup> get groups => List.unmodifiable(_groups);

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

    _sortAll();

    _isLoading = false;
    _error = null;

    notifyListeners();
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

        _sortAll();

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

          _sortAll();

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

        _sortAll();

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

          _sortAll();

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

        _sortAll();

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

          _sortAll();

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
  // COMMON
  // =======================================================

  void clear() {
    _students = const [];
    _teachers = const [];
    _groups = const [];

    _error = null;
    _isLoading = false;

    notifyListeners();
  }

  void _finishWithError(String message) {
    _isLoading = false;
    _error = message;

    notifyListeners();
  }

  void _sortAll() {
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
}
