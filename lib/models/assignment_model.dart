import 'package:flutter/foundation.dart';

import '../data/assignment_repository.dart';
import '../data/result.dart';
import '../domain/assignment.dart';

class AssignmentModel extends ChangeNotifier {
  AssignmentModel(this._repository);

  final AssignmentRepository _repository;

  static const int _pageSize = 20;

  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = false;

  String? _error;
  String _search = '';

  int _page = 1;

  List<Assignment> _assignments = const [];

  final Set<int> _completingIds = {};

  bool get isLoading => _isLoading;

  bool get isLoadingMore => _isLoadingMore;

  bool get hasMore => _hasMore;

  String? get error => _error;

  String get search => _search;

  List<Assignment> get assignments => List.unmodifiable(_assignments);

  int get count => _assignments.length;

  int get completedCount {
    return _assignments.where((assignment) => assignment.isCompleted).length;
  }

  int get remainingCount => count - completedCount;

  int get assignedRecipientCount {
    return _assignments.fold(
      0,
      (sum, assignment) => sum + assignment.recipientCount,
    );
  }

  int get completedRecipientCount {
    return _assignments.fold(
      0,
      (sum, assignment) => sum + assignment.recipientCompletedCount,
    );
  }

  bool isCompleting(int id) {
    return _completingIds.contains(id);
  }

  Assignment? byId(int id) {
    for (final assignment in _assignments) {
      if (assignment.id == id) {
        return assignment;
      }
    }

    return null;
  }

  List<Assignment> forCourse(int courseId) {
    return List.unmodifiable(
      _assignments.where((assignment) => assignment.courseId == courseId),
    );
  }

  Future<void> load({String? search}) async {
    if (search != null) {
      _search = search.trim();
    }

    _page = 1;
    _isLoading = true;
    _isLoadingMore = false;
    _error = null;

    notifyListeners();

    final result = await _repository.fetchAssignments(
      page: _page,
      limit: _pageSize,
      search: _search.isEmpty ? null : _search,
    );

    switch (result) {
      case Ok<List<Assignment>>(value: final value):
        _assignments = value;
        _hasMore = value.length == _pageSize;
        _error = null;

      case Err<List<Assignment>>(message: final message):
        _hasMore = false;
        _error = message;
    }

    _isLoading = false;

    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasMore) {
      return;
    }

    _isLoadingMore = true;
    _error = null;

    notifyListeners();

    final nextPage = _page + 1;

    final result = await _repository.fetchAssignments(
      page: nextPage,
      limit: _pageSize,
      search: _search.isEmpty ? null : _search,
    );

    switch (result) {
      case Ok<List<Assignment>>(value: final value):
        _assignments = [..._assignments, ...value];

        _page = nextPage;

        _hasMore = value.length == _pageSize;

      case Err<List<Assignment>>(message: final message):
        _error = message;
    }

    _isLoadingMore = false;

    notifyListeners();
  }

  Future<String?> complete(int id) async {
    final assignment = byId(id);

    if (assignment == null) {
      return 'Assignment not found';
    }

    if (assignment.isCompleted) {
      return null;
    }

    if (_completingIds.contains(id)) {
      return null;
    }

    _completingIds.add(id);

    notifyListeners();

    final result = await _repository.completeAssignment(id);

    String? error;

    switch (result) {
      case Ok<Assignment>(value: final updated):
        _replaceAssignment(updated);

      case Err<Assignment>(message: final message):
        error = message;
    }

    _completingIds.remove(id);

    notifyListeners();

    return error;
  }

  Future<String?> createForTeacher(TeacherAssignmentDraft draft) async {
    final result = await _repository.createTeacherAssignment(draft);

    switch (result) {
      case Ok<Assignment>(value: final created):
        _assignments = [created, ..._assignments];

        notifyListeners();

        return null;

      case Err<Assignment>(message: final message):
        return message;
    }
  }

  void _replaceAssignment(Assignment updated) {
    final index = _assignments.indexWhere((item) => item.id == updated.id);

    if (index == -1) {
      return;
    }

    final items = [..._assignments];

    items[index] = updated;

    _assignments = items;
  }

  // Legacy Lab 5 operations.

  Future<String?> add(Assignment draft) async {
    final result = await _repository.createAssignment(draft);

    switch (result) {
      case Ok<Assignment>():
        await load();
        return null;

      case Err<Assignment>(message: final message):
        return message;
    }
  }

  Future<String?> update(Assignment assignment) async {
    final result = await _repository.updateAssignment(assignment);

    switch (result) {
      case Ok<Assignment>(value: final updated):
        _replaceAssignment(updated);

        notifyListeners();

        return null;

      case Err<Assignment>(message: final message):
        return message;
    }
  }

  Future<String?> remove(int id) async {
    final result = await _repository.deleteAssignment(id);

    switch (result) {
      case Ok<void>():
        _assignments = _assignments
            .where((assignment) => assignment.id != id)
            .toList();

        notifyListeners();

        return null;

      case Err<void>(message: final message):
        return message;
    }
  }

  void clear() {
    _isLoading = false;
    _isLoadingMore = false;
    _hasMore = false;

    _error = null;
    _search = '';

    _page = 1;

    _assignments = const [];

    _completingIds.clear();

    notifyListeners();
  }
}
