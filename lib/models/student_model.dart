import 'package:flutter/foundation.dart';

import '../data/result.dart';
import '../data/student_repository.dart';
import '../domain/student.dart';

class StudentModel extends ChangeNotifier {
  StudentModel(this._repository);

  final StudentRepository _repository;

  bool _isLoading = false;
  String? _error;

  List<Student> _students = const [];

  bool get isLoading => _isLoading;

  String? get error => _error;

  List<Student> get students => List.unmodifiable(_students);

  Future<void> load({int? groupId, String? search}) async {
    _isLoading = true;
    _error = null;

    notifyListeners();

    final result = await _repository.fetchStudents(
      groupId: groupId,
      search: search,
    );

    switch (result) {
      case Ok<List<Student>>(value: final value):
        _students = value;
        _error = null;

      case Err<List<Student>>(message: final message):
        _error = message;
    }

    _isLoading = false;

    notifyListeners();
  }
}
