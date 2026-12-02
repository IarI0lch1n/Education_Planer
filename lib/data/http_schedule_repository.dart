import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/schedule_entry.dart';
import '../domain/schedule_week.dart';
import 'api_message.dart';
import 'result.dart';
import 'schedule_repository.dart';
import 'token_store.dart';

class HttpScheduleRepository implements ScheduleRepository {
  HttpScheduleRepository(this.baseUrl, this.tokens, {this.onUnauthorized});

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
  Future<Result<ScheduleWeek>> fetchCurrentSchedule({
    DateTime? date,
    int? groupId,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/schedule/current').replace(
        queryParameters: {
          if (date != null) 'date': _formatDate(date),
          if (groupId != null) 'groupId': '$groupId',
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

      return Ok(ScheduleWeek.fromJson(decoded));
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
  Future<Result<List<ScheduleEntry>>> fetchSchedule({
    int? groupId,
    String? weekType,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/schedule').replace(
        queryParameters: {
          if (groupId != null) 'groupId': '$groupId',
          if (weekType != null && weekType.trim().isNotEmpty)
            'weekType': weekType.trim(),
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
            .map((item) => ScheduleEntry.fromJson(item as Map<String, dynamic>))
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

  String _formatDate(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');

    final month = value.month.toString().padLeft(2, '0');

    final day = value.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }
}
