import 'package:flutter/foundation.dart';

import '../data/result.dart';
import '../data/teacher_repository.dart';
import '../domain/teacher.dart';

class TeacherModel extends ChangeNotifier {
  TeacherModel(this._repository);

  final TeacherRepository _repository;

  bool _isLoading = false;
  String? _error;

  List<Teacher> _teachers = const [];

  bool get isLoading => _isLoading;

  String? get error => _error;

  List<Teacher> get teachers => List.unmodifiable(_teachers);

  Future<void> load({String? search}) async {
    _isLoading = true;
    _error = null;

    notifyListeners();

    final result = await _repository.fetchTeachers(search: search);

    switch (result) {
      case Ok<List<Teacher>>(value: final value):
        _teachers = value;
        _error = null;

      case Err<List<Teacher>>(message: final message):
        _error = message;
    }

    _isLoading = false;

    notifyListeners();
  }
}
