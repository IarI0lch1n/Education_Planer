import 'dart:convert';

import 'package:http/http.dart'
    as http;

String apiMessage(
  http.Response response,
) {
  try {
    final decoded =
        jsonDecode(
      response.body,
    );

    if (decoded
        is! Map<String, dynamic>) {
      return 'Ошибка сервера '
          '(${response.statusCode})';
    }

    final error =
        decoded['error'];

    if (error
        is! Map<String, dynamic>) {
      return 'Ошибка сервера '
          '(${response.statusCode})';
    }

    final code =
        error['code'];

    final rawMessage =
        error['message'];

    final message =
        rawMessage is String
            ? rawMessage.trim()
            : '';

    if (code is! String) {
      if (message.isNotEmpty) {
        return message;
      }

      return 'Ошибка сервера '
          '(${response.statusCode})';
    }

    return switch (code) {
      'VALIDATION_ERROR' =>
        message.isNotEmpty
            ? message
            : 'Отправленные данные недействительны',

      'UNAUTHORIZED' =>
        'Неверный email или пароль',

      'FORBIDDEN' =>
        'Недостаточно прав для выполнения операции',

      'EMAIL_TAKEN' =>
        'Аккаунт с этим email уже существует',

      'NOT_FOUND' =>
        message.isNotEmpty
            ? message
            : 'Запись не существует',

      'COURSE_CODE_EXISTS' =>
        'Курс с таким кодом уже существует',

      'SCHEDULE_EXISTS' =>
        'Такая запись расписания уже существует',

      'GROUP_EXISTS' =>
        'Группа с таким названием уже существует',

      'REPLACEMENT_EXISTS' =>
        message.isNotEmpty
            ? message
            : 'Для выбранной даты уже существует замена',

      'SWAP_REPLACEMENT' =>
        message.isNotEmpty
            ? message
            : 'Эта замена является частью swap',

      'TEACHER_IN_USE' =>
        message.isNotEmpty
            ? message
            : 'Преподаватель используется в системе',

      _ => message.isNotEmpty
          ? message
          : 'Ошибка сервера ($code)',
    };
  } on FormatException {
    return 'Ошибка сервера '
        '(${response.statusCode})';
  } on TypeError {
    return 'Ошибка сервера '
        '(${response.statusCode})';
  }
}