import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeModel extends ChangeNotifier {
  static const _themeKey = 'appearance_theme';

  static const _lectureColorKey = 'schedule_lecture_color';
  static const _seminarColorKey = 'schedule_seminar_color';
  static const _laboratoryColorKey = 'schedule_laboratory_color';

  static const Color defaultLectureColor = Color(0xFF176B52);
  static const Color defaultSeminarColor = Color(0xFF8B9491);
  static const Color defaultLaboratoryColor = Color(0xFFC45A0A);

  ThemeMode _themeMode = ThemeMode.light;

  Color _lectureColor = defaultLectureColor;
  Color _seminarColor = defaultSeminarColor;
  Color _laboratoryColor = defaultLaboratoryColor;

  ThemeMode get themeMode => _themeMode;

  bool get isDark => _themeMode == ThemeMode.dark;

  Color get lectureColor => _lectureColor;
  Color get seminarColor => _seminarColor;
  Color get laboratoryColor => _laboratoryColor;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    final savedTheme = prefs.getString(_themeKey);

    _themeMode = savedTheme == 'dark' ? ThemeMode.dark : ThemeMode.light;

    final lecture = prefs.getInt(_lectureColorKey);
    final seminar = prefs.getInt(_seminarColorKey);
    final laboratory = prefs.getInt(_laboratoryColorKey);

    if (lecture != null) {
      _lectureColor = Color(lecture);
    }

    if (seminar != null) {
      _seminarColor = Color(seminar);
    }

    if (laboratory != null) {
      _laboratoryColor = Color(laboratory);
    }

    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_themeKey, mode == ThemeMode.dark ? 'dark' : 'light');

    notifyListeners();
  }

  Future<void> toggleTheme() async {
    await setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  Future<void> saveSettings({
    required ThemeMode themeMode,
    required Color lectureColor,
    required Color seminarColor,
    required Color laboratoryColor,
  }) async {
    _themeMode = themeMode;

    _lectureColor = lectureColor;
    _seminarColor = seminarColor;
    _laboratoryColor = laboratoryColor;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _themeKey,
      themeMode == ThemeMode.dark ? 'dark' : 'light',
    );

    await prefs.setInt(_lectureColorKey, lectureColor.toARGB32());

    await prefs.setInt(_seminarColorKey, seminarColor.toARGB32());

    await prefs.setInt(_laboratoryColorKey, laboratoryColor.toARGB32());

    notifyListeners();
  }

  Future<void> resetScheduleColors() async {
    _lectureColor = defaultLectureColor;
    _seminarColor = defaultSeminarColor;
    _laboratoryColor = defaultLaboratoryColor;

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_lectureColorKey);
    await prefs.remove(_seminarColorKey);
    await prefs.remove(_laboratoryColorKey);

    notifyListeners();
  }

  Color baseSessionColor(String sessionType) {
    switch (sessionType) {
      case 'seminar':
        return _seminarColor;

      case 'laboratory':
        return _laboratoryColor;

      case 'lecture':
      default:
        return _lectureColor;
    }
  }

  Color sessionColor(String sessionType, Brightness brightness) {
    final base = baseSessionColor(sessionType);

    if (brightness == Brightness.light) {
      if (sessionType == 'seminar') {
        return Color.lerp(base, Colors.white, 0.56)!;
      }

      return Color.lerp(base, Colors.white, 0.10)!;
    }

    if (sessionType == 'seminar') {
      return Color.lerp(base, Colors.black, 0.45)!;
    }

    return Color.lerp(base, Colors.black, 0.20)!;
  }

  Color sessionForeground(String sessionType, Brightness brightness) {
    final color = sessionColor(sessionType, brightness);

    return ThemeData.estimateBrightnessForColor(color) == Brightness.dark
        ? Colors.white
        : const Color(0xFF17201D);
  }

  static String colorToHex(Color color) {
    final value = color.toARGB32() & 0xFFFFFF;

    return value.toRadixString(16).padLeft(6, '0').toUpperCase();
  }

  static Color? colorFromHex(String value) {
    var raw = value.trim();

    if (raw.startsWith('#')) {
      raw = raw.substring(1);
    }

    if (!RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(raw)) {
      return null;
    }

    return Color(int.parse('FF$raw', radix: 16));
  }
}
