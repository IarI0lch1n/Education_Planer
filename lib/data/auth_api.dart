import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_message.dart';
import 'result.dart';
import 'token_store.dart';

class AuthApi {
  AuthApi(this.baseUrl, this.tokens);

  final String baseUrl;
  final TokenStore tokens;

  static const _timeout = Duration(seconds: 8);

  static const _retryDelay = Duration(milliseconds: 400);

  Future<Result<void>> register(String email, String password, String name) {
    return _post('/auth/register', {
      'email': email,
      'password': password,
      'name': name,
    });
  }

  Future<Result<void>> login(String email, String password) {
    return _post('/auth/login', {'email': email, 'password': password});
  }

  Future<void> logout() {
    return tokens.clear();
  }

  Future<Result<void>> _post(String path, Map<String, Object?> body) async {
    late final http.Response response;

    try {
      response = await _postWithRetry(path, body);
    } on SocketException {
      return const Err('Нет соединения с сервером — повторите попытку');
    } on http.ClientException {
      return const Err('Нет соединения с сервером — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    }

    if (response.statusCode != 200 && response.statusCode != 201) {
      return Err(apiMessage(response));
    }

    try {
      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        return const Err('Ответ сервера имеет неверный формат');
      }

      final token = decoded['token'];

      if (token is! String || token.isEmpty) {
        return const Err('Ответ сервера имеет неверный формат');
      }

      try {
        await tokens.save(token);
      } catch (_) {
        return const Err('Не удалось сохранить сессию');
      }

      return const Ok<void>(null);
    } on FormatException {
      return const Err('Ответ сервера имеет неверный формат');
    } on TypeError {
      return const Err('Ответ сервера имеет неверный формат');
    }
  }

  Future<http.Response> _postWithRetry(
    String path,
    Map<String, Object?> body,
  ) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await http
            .post(
              Uri.parse('$baseUrl$path'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(body),
            )
            .timeout(_timeout);
      } on SocketException {
        if (attempt == 1) {
          rethrow;
        }
      } on http.ClientException {
        if (attempt == 1) {
          rethrow;
        }
      } on TimeoutException {
        if (attempt == 1) {
          rethrow;
        }
      }

      await Future.delayed(_retryDelay);
    }

    throw StateError('Unreachable authentication retry state');
  }
}
