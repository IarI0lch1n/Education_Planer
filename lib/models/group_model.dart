import 'package:flutter/foundation.dart';

import '../data/group_repository.dart';
import '../data/result.dart';
import '../domain/academic_group.dart';

class GroupModel extends ChangeNotifier {
  GroupModel(this._repository);

  final GroupRepository _repository;

  bool _isLoading = false;
  String? _error;

  List<AcademicGroup> _groups = const [];

  bool get isLoading => _isLoading;

  String? get error => _error;

  List<AcademicGroup> get groups => List.unmodifiable(_groups);

  Future<void> load() async {
    _isLoading = true;
    _error = null;

    notifyListeners();

    final result = await _repository.fetchGroups();

    switch (result) {
      case Ok<List<AcademicGroup>>(value: final value):
        _groups = value;
        _error = null;

      case Err<List<AcademicGroup>>(message: final message):
        _error = message;
    }

    _isLoading = false;

    notifyListeners();
  }
}
