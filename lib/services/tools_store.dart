import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/arabic_utils.dart';
import '../models/mushaf_models.dart';

/// موقع المستخدم المحفوظ لحساب مواقيت الصلاة والقبلة دون إنترنت.
@immutable
class SavedLocation {
  const SavedLocation({
    required this.latitude,
    required this.longitude,
    required this.label,
    required this.isDefault,
  });

  /// مكة المكرمة: الموقع الافتراضي قبل أن يحدّد المستخدم موقعه.
  static const SavedLocation makkah = SavedLocation(
    latitude: 21.4225241,
    longitude: 39.8261818,
    label: 'مكة المكرمة',
    isDefault: true,
  );

  final double latitude;
  final double longitude;
  final String label;
  final bool isDefault;
}

/// حالة الختمة الحالية: المدة وتاريخ البدء وأبعد صفحة وصلها القارئ.
@immutable
class KhatmaPlan {
  const KhatmaPlan({
    required this.startDate,
    required this.days,
    required this.progressPage,
  });

  final DateTime startDate;
  final int days;

  /// آخر صفحة أتمّها القارئ (٠ = لم يبدأ).
  final int progressPage;

  static const int totalPages = MushafPageData.totalPages;

  double get pagesPerDay => totalPages / days;

  bool get isComplete => progressPage >= totalPages;

  double get overallProgress => (progressPage / totalPages).clamp(0.0, 1.0);

  /// رقم الورد الذي يقرؤه الآن (يبدأ من ١).
  int get currentWird {
    if (isComplete) {
      return days;
    }
    return (progressPage ~/ pagesPerDay + 1).clamp(1, days);
  }

  /// نسبة إنجاز الورد الحالي.
  double get currentWirdProgress {
    if (isComplete) {
      return 1;
    }
    final start = (currentWird - 1) * pagesPerDay;
    return ((progressPage - start) / pagesPerDay).clamp(0.0, 1.0);
  }

  /// أول صفحة وآخر صفحة في ورد معيّن.
  (int, int) wirdRange(int wird) {
    final first = ((wird - 1) * pagesPerDay).floor() + 1;
    final last = (wird * pagesPerDay).floor().clamp(first, totalPages);
    return (first, last);
  }

  /// رقم اليوم منذ بداية الختمة (يبدأ من ١).
  int dayNumber(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    return today.difference(start).inDays + 1;
  }

  /// عدد الأيام التي تأخرها القارئ عن الجدول (٠ إن كان في موعده).
  int daysBehind(DateTime now) {
    if (isComplete) {
      return 0;
    }
    final expectedWird = dayNumber(now).clamp(1, days);
    final behind = expectedWird - currentWird;
    return behind > 0 ? behind : 0;
  }

  /// عبارة التأخير بصيغة عربية سليمة، مثل: «أنت متأخر بيومين عن الختمة».
  static String behindMessage(int days) {
    final String amount;
    if (days == 1) {
      amount = 'بيوم واحد';
    } else if (days == 2) {
      amount = 'بيومين';
    } else if (days <= 10) {
      amount = 'بـ${ArabicUtils.toArabicDigits(days)} أيام';
    } else {
      amount = 'بـ${ArabicUtils.toArabicDigits(days)} يوماً';
    }
    return 'أنت متأخر $amount عن الختمة';
  }

  /// الصفحة التي يتابع منها القارئ.
  int get resumePage => (progressPage + 1).clamp(1, totalPages);

  KhatmaPlan copyWith({int? progressPage}) => KhatmaPlan(
    startDate: startDate,
    days: days,
    progressPage: progressPage ?? this.progressPage,
  );
}

/// يحفظ بيانات أدوات المسلم: الختمة، والموقع، وعدّاد السبحة.
class ToolsStore extends ChangeNotifier {
  ToolsStore._(this._prefs) {
    _location = _readLocation();
    _khatma = _readKhatma();
    _tasbihTotal = _prefs.getInt(_tasbihTotalKey) ?? 0;
  }

  static const String _latKey = 'tools_location_lat';
  static const String _lngKey = 'tools_location_lng';
  static const String _labelKey = 'tools_location_label';
  static const String _khatmaStartKey = 'tools_khatma_start';
  static const String _khatmaDaysKey = 'tools_khatma_days';
  static const String _khatmaPageKey = 'tools_khatma_page';
  static const String _tasbihTotalKey = 'tools_tasbih_total';
  static const String _alertsEnabledKey = 'tools_prayer_alerts_enabled';
  static const String _alertPrayersKey = 'tools_prayer_alerts_prayers';

  /// الصلوات المفعّل تنبيهها افتراضياً (الشروق غير مفعّل).
  static const List<String> defaultAlertPrayers = <String>[
    'fajr',
    'dhuhr',
    'asr',
    'maghrib',
    'isha',
  ];

  /// أقصى قفزة تُحتسب تقدّماً في الختمة عند تقليب الصفحات تتابعياً.
  static const int _maxSequentialStep = 2;

  final SharedPreferences _prefs;

  late SavedLocation _location;
  KhatmaPlan? _khatma;
  late int _tasbihTotal;

  static Future<ToolsStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    return ToolsStore._(prefs);
  }

  SavedLocation get location => _location;

  KhatmaPlan? get khatma => _khatma;

  int get tasbihTotal => _tasbihTotal;

  SavedLocation _readLocation() {
    final lat = _prefs.getDouble(_latKey);
    final lng = _prefs.getDouble(_lngKey);
    if (lat == null || lng == null) {
      return SavedLocation.makkah;
    }
    return SavedLocation(
      latitude: lat,
      longitude: lng,
      label: _prefs.getString(_labelKey) ?? 'موقعي',
      isDefault: false,
    );
  }

  KhatmaPlan? _readKhatma() {
    final start = _prefs.getString(_khatmaStartKey);
    final days = _prefs.getInt(_khatmaDaysKey);
    if (start == null || days == null) {
      return null;
    }
    final date = DateTime.tryParse(start);
    if (date == null) {
      return null;
    }
    return KhatmaPlan(
      startDate: date,
      days: days,
      progressPage: _prefs.getInt(_khatmaPageKey) ?? 0,
    );
  }

  Future<void> setLocation(double lat, double lng, String label) async {
    _location = SavedLocation(
      latitude: lat,
      longitude: lng,
      label: label,
      isDefault: false,
    );
    notifyListeners();
    await _prefs.setDouble(_latKey, lat);
    await _prefs.setDouble(_lngKey, lng);
    await _prefs.setString(_labelKey, label);
  }

  Future<void> startKhatma(int days) async {
    final now = DateTime.now();
    _khatma = KhatmaPlan(
      startDate: DateTime(now.year, now.month, now.day),
      days: days,
      progressPage: 0,
    );
    notifyListeners();
    await _prefs.setString(
      _khatmaStartKey,
      _khatma!.startDate.toIso8601String(),
    );
    await _prefs.setInt(_khatmaDaysKey, days);
    await _prefs.setInt(_khatmaPageKey, 0);
  }

  Future<void> cancelKhatma() async {
    _khatma = null;
    notifyListeners();
    await _prefs.remove(_khatmaStartKey);
    await _prefs.remove(_khatmaDaysKey);
    await _prefs.remove(_khatmaPageKey);
  }

  /// يحدّد تقدّم الختمة يدوياً (آخر صفحة أتمّها القارئ).
  Future<void> setKhatmaProgress(int page) async {
    final plan = _khatma;
    if (plan == null) {
      return;
    }
    final clamped = page.clamp(0, KhatmaPlan.totalPages);
    _khatma = plan.copyWith(progressPage: clamped);
    notifyListeners();
    await _prefs.setInt(_khatmaPageKey, clamped);
  }

  /// يُستدعى عند فتح صفحة في المصحف: الوصول إلى الصفحة N يعني إتمام N-1،
  /// ويُحتسب التقدّم فقط عند التقليب المتتابع حتى لا تُحسب القفزات.
  void recordPageOpened(int page) {
    final plan = _khatma;
    if (plan == null) {
      return;
    }
    final completed = page - 1;
    if (completed > plan.progressPage &&
        completed - plan.progressPage <= _maxSequentialStep) {
      setKhatmaProgress(completed);
    }
  }

  /// هل تنبيهات مواقيت الصلاة مفعّلة.
  bool get prayerAlertsEnabled => _prefs.getBool(_alertsEnabledKey) ?? false;

  /// أسماء الصلوات المفعّل تنبيهها: fajr, sunrise, dhuhr, asr, maghrib, isha.
  Set<String> get alertPrayers =>
      (_prefs.getStringList(_alertPrayersKey) ?? defaultAlertPrayers).toSet();

  Future<void> setPrayerAlertsEnabled(bool enabled) async {
    await _prefs.setBool(_alertsEnabledKey, enabled);
    notifyListeners();
  }

  Future<void> setAlertPrayer(String prayer, bool enabled) async {
    final prayers = alertPrayers;
    if (enabled) {
      prayers.add(prayer);
    } else {
      prayers.remove(prayer);
    }
    await _prefs.setStringList(_alertPrayersKey, prayers.toList());
    notifyListeners();
  }

  Future<void> addTasbih(int count) async {
    _tasbihTotal += count;
    notifyListeners();
    await _prefs.setInt(_tasbihTotalKey, _tasbihTotal);
  }
}
