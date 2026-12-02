import 'package:flutter/foundation.dart';

import '../data/result.dart';
import '../data/schedule_repository.dart';
import '../domain/schedule_entry.dart';
import '../domain/schedule_week.dart';

class ScheduleModel extends ChangeNotifier {
  ScheduleModel(this._repository);

  final ScheduleRepository _repository;

  bool _isLoading = false;
  String? _error;

  ScheduleWeek? _currentWeek;

  bool get isLoading => _isLoading;

  String? get error => _error;

  ScheduleWeek? get currentWeek => _currentWeek;

  List<ScheduleEntry> get entries =>
      List.unmodifiable(_currentWeek?.entries ?? const []);

  Future<void> loadCurrent({DateTime? date, int? groupId}) async {
    _isLoading = true;
    _error = null;

    notifyListeners();

    final result = await _repository.fetchCurrentSchedule(
      date: date,
      groupId: groupId,
    );

    switch (result) {
      case Ok<ScheduleWeek>(value: final value):
        _currentWeek = value;
        _error = null;

      case Err<ScheduleWeek>(message: final message):
        _error = message;
    }

    _isLoading = false;

    notifyListeners();
  }

  List<ScheduleEntry> forDay(String weekday) {
    return List.unmodifiable(
      entries.where((entry) => entry.weekday == weekday),
    );
  }

  void clear() {
    _currentWeek = null;
    _error = null;
    _isLoading = false;

    notifyListeners();
  }
}
