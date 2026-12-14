import 'package:adhan_dart/adhan_dart.dart';
import 'package:hijri/hijri_calendar.dart';

import '../core/arabic_utils.dart';
import 'tools_store.dart';

/// وقت صلاة واحد معروض في الواجهة.
class PrayerSlot {
  const PrayerSlot(this.prayer, this.name, this.time);

  final Prayer prayer;
  final String name;
  final DateTime time;
}

/// مواقيت يوم كامل مع الصلاة القادمة.
class DayPrayerTimes {
  const DayPrayerTimes({required this.slots, required this.next});

  /// الفجر، الشروق، الظهر، العصر، المغرب، العشاء.
  final List<PrayerSlot> slots;

  /// الصلاة القادمة (قد تكون فجر الغد).
  final PrayerSlot next;
}

/// تنبيه صلاة مجدول.
class PrayerAlert {
  const PrayerAlert({
    required this.id,
    required this.key,
    required this.name,
    required this.time,
  });

  final int id;

  /// المفتاح الثابت: fajr, sunrise, dhuhr, asr, maghrib, isha.
  final String key;
  final String name;
  final DateTime time;
}

/// حساب مواقيت الصلاة والقبلة والتاريخ الهجري محلياً دون إنترنت،
/// وفق تقويم أم القرى.
abstract final class PrayerService {
  static const Map<Prayer, String> _names = <Prayer, String>{
    Prayer.fajr: 'الفجر',
    Prayer.sunrise: 'الشروق',
    Prayer.dhuhr: 'الظهر',
    Prayer.asr: 'العصر',
    Prayer.maghrib: 'المغرب',
    Prayer.isha: 'العشاء',
  };

  static PrayerTimes _timesFor(SavedLocation location, DateTime date) {
    return PrayerTimes(
      coordinates: Coordinates(location.latitude, location.longitude),
      date: DateTime(date.year, date.month, date.day),
      calculationParameters: CalculationMethodParameters.ummAlQura(),
      precision: true,
    );
  }

  static DayPrayerTimes today(SavedLocation location, DateTime now) {
    final times = _timesFor(location, now);
    final slots = <PrayerSlot>[
      for (final prayer in _names.keys)
        PrayerSlot(
          prayer,
          _names[prayer]!,
          times.timeForPrayer(prayer).toLocal(),
        ),
    ];
    final upcoming = slots.where((s) => s.time.isAfter(now)).toList();
    final PrayerSlot next;
    if (upcoming.isNotEmpty) {
      next = upcoming.first;
    } else {
      final tomorrow = _timesFor(location, now.add(const Duration(days: 1)));
      next = PrayerSlot(
        Prayer.fajr,
        _names[Prayer.fajr]!,
        tomorrow.fajr.toLocal(),
      );
    }
    return DayPrayerTimes(slots: slots, next: next);
  }

  /// المفتاح الثابت للصلاة المستخدم في الإعدادات.
  static String keyOf(Prayer prayer) => switch (prayer) {
    Prayer.fajr => 'fajr',
    Prayer.sunrise => 'sunrise',
    Prayer.dhuhr => 'dhuhr',
    Prayer.asr => 'asr',
    Prayer.maghrib => 'maghrib',
    Prayer.isha => 'isha',
    _ => prayer.name,
  };

  /// الصلوات المعروضة بترتيبها مع أسمائها العربية.
  static Map<String, String> get prayerNames => <String, String>{
    for (final entry in _names.entries) keyOf(entry.key): entry.value,
  };

  /// تنبيهات الأيام القادمة للصلوات المختارة، مرتبة زمنياً،
  /// بدءاً من اليوم ولا تشمل ما مضى وقته.
  static List<PrayerAlert> upcomingAlerts(
    SavedLocation location,
    DateTime now, {
    required Set<String> enabled,
    int days = 14,
  }) {
    final alerts = <PrayerAlert>[];
    final prayers = _names.keys.toList();
    for (var day = 0; day < days; day++) {
      final date = DateTime(now.year, now.month, now.day + day);
      final times = _timesFor(location, date);
      for (var i = 0; i < prayers.length; i++) {
        final key = keyOf(prayers[i]);
        if (!enabled.contains(key)) continue;
        final time = times.timeForPrayer(prayers[i]).toLocal();
        if (!time.isAfter(now)) continue;
        alerts.add(
          PrayerAlert(
            id: day * 10 + i,
            key: key,
            name: _names[prayers[i]]!,
            time: time,
          ),
        );
      }
    }
    return alerts;
  }

  /// اتجاه القبلة بالدرجات من الشمال الجغرافي باتجاه عقارب الساعة.
  static double qiblaBearing(SavedLocation location) =>
      Qibla.qibla(Coordinates(location.latitude, location.longitude));

  /// التاريخ الهجري بتقويم أم القرى، مثل: ٢٠ جمادى الآخرة ١٤٤٨ هـ.
  static HijriCalendar hijri(DateTime date) {
    HijriCalendar.setLocal('ar');
    return HijriCalendar.fromDate(date);
  }

  static String hijriMonthName(DateTime date) => hijri(date).getLongMonthName();

  static String hijriLong(DateTime date) {
    final h = hijri(date);
    return '${ArabicUtils.toArabicDigits(h.hDay)} ${h.getLongMonthName()} '
        '${ArabicUtils.toArabicDigits(h.hYear)} هـ';
  }

  /// وقت بصيغة ١٢ ساعة بالأرقام العربية، مثل: ٤:٥٤ ص.
  static String formatTime(DateTime time) {
    final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minutes = time.minute.toString().padLeft(2, '0');
    final suffix = time.hour < 12 ? 'ص' : 'م';
    return '${ArabicUtils.toArabicDigits(hour12)}:'
        '${ArabicUtils.toArabicDigits(minutes)} $suffix';
  }

  /// مدة العدّ التنازلي بصيغة ساعات:دقائق:ثوانٍ.
  static String formatCountdown(Duration d) {
    final safe = d.isNegative ? Duration.zero : d;
    String two(int n) => n.toString().padLeft(2, '0');
    final text =
        '${two(safe.inHours)}:${two(safe.inMinutes % 60)}:'
        '${two(safe.inSeconds % 60)}';
    return ArabicUtils.toArabicDigits(text);
  }
}
