import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/assignment.dart';
import 'api_message.dart';
import 'assignment_repository.dart';
import 'result.dart';
import 'token_store.dart';

class HttpAssignmentRepository implements AssignmentRepository {
  HttpAssignmentRepository(this.baseUrl, this.tokens, {this.onUnauthorized});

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

  @override
  Future<Result<List<Assignment>>> fetchAssignments({
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/assignments').replace(
        queryParameters: {
          'page': '$page',
          'limit': '$limit',
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
        },
      );

      final response = await http
          .get(uri, headers: await _headers())
          .timeout(_timeout);

      if (response.statusCode == 401) {
        return Err(await _sessionDied());
      }

      if (response.statusCode != 200) {
        return Err(apiMessage(response));
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        return const Err('Ответ сервера имеет неверный формат');
      }

      final items = decoded['items'];

      if (items is! List<dynamic>) {
        return const Err('Ответ сервера имеет неверный формат');
      }

      return Ok(
        items
            .whereType<Map<String, dynamic>>()
            .map(Assignment.fromJson)
            .toList(),
      );
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on FormatException {
      return const Err('Ответ не тот, что обещан');
    } on TypeError {
      return const Err('Ответ не тот, что обещан');
    } on http.ClientException {
      return const Err('Нет сети — повторите попытку');
    }
  }

  @override
  Future<Result<Assignment>> fetchAssignmentById(int id) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/assignments/$id'), headers: await _headers())
          .timeout(_timeout);

      if (response.statusCode == 401) {
        return Err(await _sessionDied());
      }

      if (response.statusCode != 200) {
        return Err(apiMessage(response));
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        return const Err('Ответ сервера имеет неверный формат');
      }

      return Ok(Assignment.fromJson(decoded));
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on FormatException {
      return const Err('Ответ не тот, что обещан');
    } on TypeError {
      return const Err('Ответ не тот, что обещан');
    } on http.ClientException {
      return const Err('Нет сети — повторите попытку');
    }
  }

  @override
  Future<Result<Assignment>> completeAssignment(int id) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/assignments/$id/complete'),
            headers: await _headers(),
          )
          .timeout(_timeout);

      if (response.statusCode == 401) {
        return Err(await _sessionDied());
      }

      if (response.statusCode != 200) {
        return Err(apiMessage(response));
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        return const Err('Ответ сервера имеет неверный формат');
      }

      return Ok(Assignment.fromJson(decoded));
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on FormatException {
      return const Err('Ответ не тот, что обещан');
    } on TypeError {
      return const Err('Ответ не тот, что обещан');
    } on http.ClientException {
      return const Err('Нет сети — повторите попытку');
    }
  }

  @override
  Future<Result<Assignment>> createTeacherAssignment(
    TeacherAssignmentDraft draft,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/teacher/assignments'),
            headers: await _headers(),
            body: jsonEncode(draft.toJson()),
          )
          .timeout(_timeout);

      if (response.statusCode == 401) {
        return Err(await _sessionDied());
      }

      if (response.statusCode != 201) {
        return Err(apiMessage(response));
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        return const Err('Ответ сервера имеет неверный формат');
      }

      return Ok(Assignment.fromJson(decoded));
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on FormatException {
      return const Err('Ответ не тот, что обещан');
    } on TypeError {
      return const Err('Ответ не тот, что обещан');
    } on http.ClientException {
      return const Err('Нет сети — повторите попытку');
    }
  }

  // -------------------------------------------------
  // Legacy Lab 5 operations.
  // -------------------------------------------------

  @override
  Future<Result<Assignment>> createAssignment(Assignment assignment) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/assignments'),
            headers: await _headers(),
            body: jsonEncode(assignment.toJson()),
          )
          .timeout(_timeout);

      if (response.statusCode == 401) {
        return Err(await _sessionDied());
      }

      if (response.statusCode != 201) {
        return Err(apiMessage(response));
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        return const Err('Ответ сервера имеет неверный формат');
      }

      return Ok(Assignment.fromJson(decoded));
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on FormatException {
      return const Err('Ответ не тот, что обещан');
    } on TypeError {
      return const Err('Ответ не тот, что обещан');
    } on http.ClientException {
      return const Err('Нет сети — повторите попытку');
    }
  }

  @override
  Future<Result<Assignment>> updateAssignment(Assignment assignment) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/assignments/${assignment.id}'),
            headers: await _headers(),
            body: jsonEncode(assignment.toJson()),
          )
          .timeout(_timeout);

      if (response.statusCode == 401) {
        return Err(await _sessionDied());
      }

      if (response.statusCode != 200) {
        return Err(apiMessage(response));
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        return const Err('Ответ сервера имеет неверный формат');
      }

      return Ok(Assignment.fromJson(decoded));
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on FormatException {
      return const Err('Ответ не тот, что обещан');
    } on TypeError {
      return const Err('Ответ не тот, что обещан');
    } on http.ClientException {
      return const Err('Нет сети — повторите попытку');
    }
  }

  @override
  Future<Result<void>> deleteAssignment(int id) async {
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/assignments/$id'),
            headers: await _headers(),
          )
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
    } on FormatException {
      return const Err('Ответ не тот, что обещан');
    } on TypeError {
      return const Err('Ответ не тот, что обещан');
    } on http.ClientException {
      return const Err('Нет сети — повторите попытку');
    }
  }
}
