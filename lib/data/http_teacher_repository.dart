import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/teacher.dart';
import 'api_message.dart';
import 'result.dart';
import 'teacher_repository.dart';
import 'token_store.dart';

class HttpTeacherRepository implements TeacherRepository {
  HttpTeacherRepository(this.baseUrl, this.tokens, {this.onUnauthorized});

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
  Future<Result<List<Teacher>>> fetchTeachers({String? search}) async {
    try {
      final uri = Uri.parse('$baseUrl/teachers').replace(
        queryParameters: {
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

      final teachers = items
          .map((item) => Teacher.fromJson(item as Map<String, dynamic>))
          .toList();

      return Ok(teachers);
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
  Future<Result<Teacher>> fetchTeacherById(int id) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/teachers/$id'), headers: await _headers())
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

      return Ok(Teacher.fromJson(decoded));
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
