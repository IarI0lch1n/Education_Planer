import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/academic_group.dart';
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
    required Uri uri,
    required Set<int> expectedStatuses,
    Map<String, dynamic>? body,
  }) async {
    try {
      final request = http.Request(method, uri);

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

  // =======================================================
  // STUDENTS
  // =======================================================

  @override
  Future<Result<List<Student>>> fetchStudents() async {
    final result = await _request(
      method: 'GET',
      uri: Uri.parse('$baseUrl/students'),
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
      uri: Uri.parse('$baseUrl/admin/students'),
      expectedStatuses: {201},
      body: {
        'fullName': fullName,
        'email': email,
        'password': password,
        'groupId': groupId,
        'admissionYear': admissionYear,
      },
    );

    switch (result) {
      case Ok<Map<String, dynamic>>(value: final body):
        return Ok(Student.fromJson(body));

      case Err<Map<String, dynamic>>(message: final message):
        return Err(message);
    }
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
      uri: Uri.parse('$baseUrl/admin/students/$id'),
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

    switch (result) {
      case Ok<Map<String, dynamic>>(value: final body):
        return Ok(Student.fromJson(body));

      case Err<Map<String, dynamic>>(message: final message):
        return Err(message);
    }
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
      uri: Uri.parse('$baseUrl/teachers'),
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
      uri: Uri.parse('$baseUrl/admin/teachers'),
      expectedStatuses: {201},
      body: {
        'fullName': fullName,
        'email': email,
        'password': password,
        'faculty': faculty,
        'department': department,
      },
    );

    switch (result) {
      case Ok<Map<String, dynamic>>(value: final body):
        return Ok(Teacher.fromJson(body));

      case Err<Map<String, dynamic>>(message: final message):
        return Err(message);
    }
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
      uri: Uri.parse('$baseUrl/admin/teachers/$id'),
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

    switch (result) {
      case Ok<Map<String, dynamic>>(value: final body):
        return Ok(Teacher.fromJson(body));

      case Err<Map<String, dynamic>>(message: final message):
        return Err(message);
    }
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
      uri: Uri.parse('$baseUrl/groups'),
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
      uri: Uri.parse('$baseUrl/admin/groups'),
      expectedStatuses: {201},
      body: {
        'name': name,
        'faculty': faculty,
        'department': department,
        'studyYear': studyYear,
        'admissionYear': admissionYear,
      },
    );

    switch (result) {
      case Ok<Map<String, dynamic>>(value: final body):
        return Ok(AcademicGroup.fromJson(body));

      case Err<Map<String, dynamic>>(message: final message):
        return Err(message);
    }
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
      uri: Uri.parse('$baseUrl/admin/groups/$id'),
      expectedStatuses: {200},
      body: {
        'name': name,
        'faculty': faculty,
        'department': department,
        'studyYear': studyYear,
        'admissionYear': admissionYear,
      },
    );

    switch (result) {
      case Ok<Map<String, dynamic>>(value: final body):
        return Ok(AcademicGroup.fromJson(body));

      case Err<Map<String, dynamic>>(message: final message):
        return Err(message);
    }
  }

  @override
  Future<Result<void>> deleteGroup(int id) {
    return _delete('/admin/groups/$id');
  }
}
