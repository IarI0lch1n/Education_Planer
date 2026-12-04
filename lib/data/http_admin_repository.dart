import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/academic_group.dart';
import '../domain/course.dart';
import '../domain/schedule_change.dart';
import '../domain/schedule_entry.dart';
import '../domain/student.dart';
import '../domain/teacher.dart';
import 'admin_repository.dart';
import 'api_message.dart';
import 'result.dart';
import 'token_store.dart';

class HttpAdminRepository implements AdminRepository {
  HttpAdminRepository(this.baseUrl, this.tokens, {this.onUnauthorized});

  final String baseUrl;
  final TokenStore tokens;

  final void Function()? onUnauthorized;

  static const _timeout = Duration(seconds: 8);

  Future<Map<String, String>> _headers() async {
    final token = await tokens.read();

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${token ?? ''}',
    };
  }

  Future<String> _sessionDied() async {
    await tokens.clear();

    onUnauthorized?.call();

    return 'Сессия истекла — войдите снова';
  }

  Future<Result<Map<String, dynamic>>> _request({
    required String method,
    required String path,
    required Set<int> expectedStatuses,
    Map<String, dynamic>? body,
  }) async {
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'));

      request.headers.addAll(await _headers());

      if (body != null) {
        request.body = jsonEncode(body);
      }

      final streamed = await request.send().timeout(_timeout);

      final response = await http.Response.fromStream(streamed)
          .timeout(_timeout);

      if (response.statusCode == 401) {
        return Err(await _sessionDied());
      }

      if (!expectedStatuses.contains(response.statusCode)) {
        return Err(apiMessage(response));
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        return const Err('Ответ сервера имеет неверный формат');
      }

      return Ok(decoded);
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on FormatException {
      return const Err('Ответ сервера имеет неверный формат');
    } on TypeError {
      return const Err('Ответ сервера имеет неверный формат');
    } on http.ClientException {
      return const Err('Нет сети — повторите попытку');
    }
  }

  Future<Result<void>> _delete(String path) async {
    try {
      final response = await http
          .delete(Uri.parse('$baseUrl$path'), headers: await _headers())
          .timeout(_timeout);

      if (response.statusCode == 401) {
        return Err(await _sessionDied());
      }

      if (response.statusCode != 204) {
        return Err(apiMessage(response));
      }

      return const Ok<void>(null);
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on http.ClientException {
      return const Err('Нет сети — повторите попытку');
    }
  }

  String _date(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');

    final month = date.month.toString().padLeft(2, '0');

    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // =======================================================
  // STUDENTS
  // =======================================================

  @override
  Future<Result<List<Student>>> fetchStudents() async {
    final result = await _request(
      method: 'GET',
      path: '/students',
      expectedStatuses: {200},
    );

    switch (result) {
      case Ok<Map<String, dynamic>>(value: final body):
        final items = body['items'];

        if (items is! List<dynamic>) {
          return const Err('Ответ сервера имеет неверный формат');
        }

        return Ok(
          items
              .whereType<Map<String, dynamic>>()
              .map(Student.fromJson)
              .toList(),
        );

      case Err<Map<String, dynamic>>(message: final message):
        return Err(message);
    }
  }

  @override
  Future<Result<Student>> createStudent({
    required String fullName,
    required String email,
    required String password,
    required int groupId,
    required int admissionYear,
  }) async {
    final result = await _request(
      method: 'POST',
      path: '/admin/students',
      expectedStatuses: {201},
      body: {
        'fullName': fullName,
        'email': email,
        'password': password,
        'groupId': groupId,
        'admissionYear': admissionYear,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(Student.fromJson(body)),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
  Future<Result<Student>> updateStudent({
    required int id,
    required String fullName,
    required String email,
    required int groupId,
    required int admissionYear,
    String? password,
  }) async {
    final result = await _request(
      method: 'PUT',
      path: '/admin/students/$id',
      expectedStatuses: {200},
      body: {
        'fullName': fullName,
        'email': email,
        'groupId': groupId,
        'admissionYear': admissionYear,
        if (password != null && password.trim().isNotEmpty)
          'password': password,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(Student.fromJson(body)),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
  Future<Result<void>> deleteStudent(int id) {
    return _delete('/admin/students/$id');
  }

  // =======================================================
  // TEACHERS
  // =======================================================

  @override
  Future<Result<List<Teacher>>> fetchTeachers() async {
    final result = await _request(
      method: 'GET',
      path: '/teachers',
      expectedStatuses: {200},
    );

    switch (result) {
      case Ok<Map<String, dynamic>>(value: final body):
        final items = body['items'];

        if (items is! List<dynamic>) {
          return const Err('Ответ сервера имеет неверный формат');
        }

        return Ok(
          items
              .whereType<Map<String, dynamic>>()
              .map(Teacher.fromJson)
              .toList(),
        );

      case Err<Map<String, dynamic>>(message: final message):
        return Err(message);
    }
  }

  @override
  Future<Result<Teacher>> createTeacher({
    required String fullName,
    required String email,
    required String password,
    required String faculty,
    required String department,
  }) async {
    final result = await _request(
      method: 'POST',
      path: '/admin/teachers',
      expectedStatuses: {201},
      body: {
        'fullName': fullName,
        'email': email,
        'password': password,
        'faculty': faculty,
        'department': department,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(Teacher.fromJson(body)),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
  Future<Result<Teacher>> updateTeacher({
    required int id,
    required String fullName,
    required String email,
    required String faculty,
    required String department,
    String? password,
  }) async {
    final result = await _request(
      method: 'PUT',
      path: '/admin/teachers/$id',
      expectedStatuses: {200},
      body: {
        'fullName': fullName,
        'email': email,
        'faculty': faculty,
        'department': department,
        if (password != null && password.trim().isNotEmpty)
          'password': password,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(Teacher.fromJson(body)),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
  Future<Result<void>> deleteTeacher(int id) {
    return _delete('/admin/teachers/$id');
  }

  // =======================================================
  // GROUPS
  // =======================================================

  @override
  Future<Result<List<AcademicGroup>>> fetchGroups() async {
    final result = await _request(
      method: 'GET',
      path: '/groups',
      expectedStatuses: {200},
    );

    switch (result) {
      case Ok<Map<String, dynamic>>(value: final body):
        final items = body['items'];

        if (items is! List<dynamic>) {
          return const Err('Ответ сервера имеет неверный формат');
        }

        return Ok(
          items
              .whereType<Map<String, dynamic>>()
              .map(AcademicGroup.fromJson)
              .toList(),
        );

      case Err<Map<String, dynamic>>(message: final message):
        return Err(message);
    }
  }

  @override
  Future<Result<AcademicGroup>> createGroup({
    required String name,
    required String faculty,
    required String department,
    required int studyYear,
    required int admissionYear,
  }) async {
    final result = await _request(
      method: 'POST',
      path: '/admin/groups',
      expectedStatuses: {201},
      body: {
        'name': name,
        'faculty': faculty,
        'department': department,
        'studyYear': studyYear,
        'admissionYear': admissionYear,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(
        AcademicGroup.fromJson(body),
      ),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
  Future<Result<AcademicGroup>> updateGroup({
    required int id,
    required String name,
    required String faculty,
    required String department,
    required int studyYear,
    required int admissionYear,
  }) async {
    final result = await _request(
      method: 'PUT',
      path: '/admin/groups/$id',
      expectedStatuses: {200},
      body: {
        'name': name,
        'faculty': faculty,
        'department': department,
        'studyYear': studyYear,
        'admissionYear': admissionYear,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(
        AcademicGroup.fromJson(body),
      ),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
  Future<Result<void>> deleteGroup(int id) {
    return _delete('/admin/groups/$id');
  }

  // =======================================================
  // COURSES
  // =======================================================

  @override
  Future<Result<List<Course>>> fetchCourses() async {
    final result = await _request(
      method: 'GET',
      path: '/courses?page=1&limit=100',
      expectedStatuses: {200},
    );

    switch (result) {
      case Ok<Map<String, dynamic>>(value: final body):
        final items = body['items'];

        if (items is! List<dynamic>) {
          return const Err('Ответ сервера имеет неверный формат');
        }

        return Ok(
          items.whereType<Map<String, dynamic>>().map(Course.fromJson).toList(),
        );

      case Err<Map<String, dynamic>>(message: final message):
        return Err(message);
    }
  }

  @override
  Future<Result<Course>> createCourse({
    required String name,
    required String code,
    required int teacherId,
    required List<int> groupIds,
  }) async {
    final result = await _request(
      method: 'POST',
      path: '/admin/courses',
      expectedStatuses: {201},
      body: {
        'name': name,
        'code': code,
        'teacherId': teacherId,
        'groupIds': groupIds,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(Course.fromJson(body)),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
  Future<Result<Course>> updateCourse({
    required int id,
    required String name,
    required String code,
    required int teacherId,
    required List<int> groupIds,
  }) async {
    final result = await _request(
      method: 'PUT',
      path: '/admin/courses/$id',
      expectedStatuses: {200},
      body: {
        'name': name,
        'code': code,
        'teacherId': teacherId,
        'groupIds': groupIds,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(Course.fromJson(body)),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
  Future<Result<void>> deleteCourse(int id) {
    return _delete('/admin/courses/$id');
  }

  // =======================================================
  // SCHEDULE
  // =======================================================

  @override
  Future<Result<List<ScheduleEntry>>> fetchSchedule() async {
    final result = await _request(
      method: 'GET',
      path: '/schedule',
      expectedStatuses: {200},
    );

    switch (result) {
      case Ok<Map<String, dynamic>>(value: final body):
        final items = body['items'];

        if (items is! List<dynamic>) {
          return const Err('Ответ сервера имеет неверный формат');
        }

        return Ok(
          items
              .whereType<Map<String, dynamic>>()
              .map(ScheduleEntry.fromJson)
              .toList(),
        );

      case Err<Map<String, dynamic>>(message: final message):
        return Err(message);
    }
  }

  @override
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
  }) async {
    final result = await _request(
      method: 'POST',
      path: '/admin/schedule',
      expectedStatuses: {201},
      body: {
        'courseId': courseId,
        'teacherId': teacherId,
        'groupIds': groupIds,
        'sessionType': sessionType,
        'weekday': weekday,
        'startTime': startTime,
        'endTime': endTime,
        'room': room,
        'weekType': weekType,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(
        ScheduleEntry.fromJson(body),
      ),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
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
  }) async {
    final result = await _request(
      method: 'PUT',
      path: '/admin/schedule/$id',
      expectedStatuses: {200},
      body: {
        'courseId': courseId,
        'teacherId': teacherId,
        'groupIds': groupIds,
        'sessionType': sessionType,
        'weekday': weekday,
        'startTime': startTime,
        'endTime': endTime,
        'room': room,
        'weekType': weekType,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(
        ScheduleEntry.fromJson(body),
      ),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
  Future<Result<void>> deleteScheduleEntry(int id) {
    return _delete('/admin/schedule/$id');
  }

  // =======================================================
  // REPLACEMENTS
  // =======================================================

  @override
  Future<Result<List<ScheduleReplacement>>> fetchReplacements() async {
    final result = await _request(
      method: 'GET',
      path: '/admin/schedule/replacements',
      expectedStatuses: {200},
    );

    switch (result) {
      case Ok<Map<String, dynamic>>(value: final body):
        final items = body['items'];

        if (items is! List<dynamic>) {
          return const Err('Ответ сервера имеет неверный формат');
        }

        return Ok(
          items
              .whereType<Map<String, dynamic>>()
              .map(ScheduleReplacement.fromJson)
              .toList(),
        );

      case Err<Map<String, dynamic>>(message: final message):
        return Err(message);
    }
  }

  @override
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
  }) async {
    final result = await _request(
      method: 'POST',
      path: '/admin/schedule/replacements',
      expectedStatuses: {201},
      body: {
        'scheduleEntryId': scheduleEntryId,
        'date': _date(date),
        'courseId': courseId,
        'teacherId': teacherId,
        'sessionType': sessionType,
        'startTime': startTime,
        'endTime': endTime,
        'room': room,
        'reason': reason,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(
        ScheduleReplacement.fromJson(body),
      ),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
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
  }) async {
    final result = await _request(
      method: 'PUT',
      path: '/admin/schedule/replacements/$id',
      expectedStatuses: {200},
      body: {
        'scheduleEntryId': scheduleEntryId,
        'date': _date(date),
        'courseId': courseId,
        'teacherId': teacherId,
        'sessionType': sessionType,
        'startTime': startTime,
        'endTime': endTime,
        'room': room,
        'reason': reason,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(
        ScheduleReplacement.fromJson(body),
      ),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
  Future<Result<void>> deleteReplacement(int id) {
    return _delete('/admin/schedule/replacements/$id');
  }

  // =======================================================
  // SWAPS
  // =======================================================

  @override
  Future<Result<List<ScheduleSwap>>> fetchSwaps() async {
    final result = await _request(
      method: 'GET',
      path: '/admin/schedule/swaps',
      expectedStatuses: {200},
    );

    switch (result) {
      case Ok<Map<String, dynamic>>(value: final body):
        final items = body['items'];

        if (items is! List<dynamic>) {
          return const Err('Ответ сервера имеет неверный формат');
        }

        return Ok(
          items
              .whereType<Map<String, dynamic>>()
              .map(ScheduleSwap.fromJson)
              .toList(),
        );

      case Err<Map<String, dynamic>>(message: final message):
        return Err(message);
    }
  }

  @override
  Future<Result<ScheduleSwap>> createSwap({
    required int firstScheduleEntryId,
    required DateTime firstDate,
    required int secondScheduleEntryId,
    required DateTime secondDate,
    required String reason,
  }) async {
    final result = await _request(
      method: 'POST',
      path: '/admin/schedule/swaps',
      expectedStatuses: {201},
      body: {
        'firstScheduleEntryId': firstScheduleEntryId,
        'firstDate': _date(firstDate),
        'secondScheduleEntryId': secondScheduleEntryId,
        'secondDate': _date(secondDate),
        'reason': reason,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(
        ScheduleSwap.fromJson(body),
      ),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
  Future<Result<ScheduleSwap>> updateSwap({
    required String id,
    required int firstScheduleEntryId,
    required DateTime firstDate,
    required int secondScheduleEntryId,
    required DateTime secondDate,
    required String reason,
  }) async {
    final result = await _request(
      method: 'PUT',
      path: '/admin/schedule/swaps/$id',
      expectedStatuses: {200},
      body: {
        'firstScheduleEntryId': firstScheduleEntryId,
        'firstDate': _date(firstDate),
        'secondScheduleEntryId': secondScheduleEntryId,
        'secondDate': _date(secondDate),
        'reason': reason,
      },
    );

    return switch (result) {
      Ok<Map<String, dynamic>>(value: final body) => Ok(
        ScheduleSwap.fromJson(body),
      ),
      Err<Map<String, dynamic>>(message: final message) => Err(message),
    };
  }

  @override
  Future<Result<void>> deleteSwap(String id) {
    return _delete('/admin/schedule/swaps/$id');
  }
}
