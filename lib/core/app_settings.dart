import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/quran_models.dart';
import 'theme.dart';

/// إعدادات المستخدم المحفوظة عبر `shared_preferences`:
/// الوضع الليلي، حجم خط المصحف، وفاصل القراءة.
class AppSettings extends ChangeNotifier {
  AppSettings._(this._prefs) {
    _isDarkMode = _prefs.getBool(_darkModeKey) ?? false;
    _fontSize = (_prefs.getDouble(_fontSizeKey) ?? QuranFontSize.defaultSize)
        .clamp(QuranFontSize.min, QuranFontSize.max)
        .toDouble();
    _bookmark = _readBookmark();
  }

  static const String _darkModeKey = 'settings_dark_mode';
  static const String _fontSizeKey = 'settings_quran_font_size';
  static const String _bookmarkKey = 'reading_bookmark';
  static const String _dedicationSeenKey = 'dedication_seen';

  final SharedPreferences _prefs;

  late bool _isDarkMode;
  late double _fontSize;
  ReadingBookmark? _bookmark;

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettings._(prefs);
  }

  bool get isDarkMode => _isDarkMode;

  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  double get fontSize => _fontSize;

  bool get canIncreaseFont => _fontSize < QuranFontSize.max;

  bool get canDecreaseFont => _fontSize > QuranFontSize.min;

  ReadingBookmark? get bookmark => _bookmark;

  /// هل عُرضت صفحة الإهداء عند أول تشغيل.
  bool get dedicationSeen => _prefs.getBool(_dedicationSeenKey) ?? false;

  Future<void> markDedicationSeen() => _prefs.setBool(_dedicationSeenKey, true);

  Future<void> toggleDarkMode() async {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
    await _prefs.setBool(_darkModeKey, _isDarkMode);
  }

  Future<void> setFontSize(double value) async {
    final clamped = value
        .clamp(QuranFontSize.min, QuranFontSize.max)
        .toDouble();
    if (clamped == _fontSize) {
      return;
    }
    _fontSize = clamped;
    notifyListeners();
    await _prefs.setDouble(_fontSizeKey, _fontSize);
  }

  Future<void> increaseFontSize() =>
      setFontSize(_fontSize + QuranFontSize.step);

  Future<void> decreaseFontSize() =>
      setFontSize(_fontSize - QuranFontSize.step);

  Future<void> saveBookmark({
    required int chapterId,
    required String chapterName,
    required int verseNumber,
    int? pageNumber,
  }) async {
    _bookmark = ReadingBookmark(
      chapterId: chapterId,
      chapterName: chapterName,
      verseNumber: verseNumber,
      savedAt: DateTime.now(),
      pageNumber: pageNumber,
    );
    notifyListeners();
    await _prefs.setString(_bookmarkKey, jsonEncode(_bookmark!.toJson()));
  }

  Future<void> clearBookmark() async {
    _bookmark = null;
    notifyListeners();
    await _prefs.remove(_bookmarkKey);
  }

  ReadingBookmark? _readBookmark() {
    final raw = _prefs.getString(_bookmarkKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return ReadingBookmark.fromJson(decoded);
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}
