import 'package:flutter/foundation.dart';

import '../data/result.dart';
import '../data/user_repository.dart';
import '../domain/app_user.dart';

class UserModel extends ChangeNotifier {
  UserModel(this._repository);

  final UserRepository _repository;

  bool _isLoading = false;
  String? _error;
  AppUser? _user;

  bool get isLoading => _isLoading;

  String? get error => _error;

  AppUser? get user => _user;

  bool get isLoaded => _user != null;

  Future<void> load() async {
    _isLoading = true;
    _error = null;

    notifyListeners();

    final result = await _repository.fetchMe();

    switch (result) {
      case Ok<AppUser>(value: final value):
        _user = value;
        _error = null;

      case Err<AppUser>(message: final message):
        _error = message;
    }

    _isLoading = false;

    notifyListeners();
  }

  void clear() {
    _user = null;
    _error = null;
    _isLoading = false;

    notifyListeners();
  }
}
