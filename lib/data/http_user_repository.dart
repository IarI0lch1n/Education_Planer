import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/app_user.dart';
import 'api_message.dart';
import 'result.dart';
import 'token_store.dart';
import 'user_repository.dart';

class HttpUserRepository implements UserRepository {
  HttpUserRepository(this.baseUrl, this.tokens, {this.onUnauthorized});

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
  Future<Result<AppUser>> fetchMe() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/me'), headers: await _headers())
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

      return Ok(AppUser.fromJson(decoded));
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
