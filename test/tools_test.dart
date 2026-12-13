import 'package:flutter_test/flutter_test.dart';
import 'package:tibyan/services/prayer_service.dart';
import 'package:tibyan/services/tasbih_matcher.dart';
import 'package:tibyan/services/tools_store.dart';

void main() {
  group('KhatmaPlan', () {
    final start = DateTime(2026, 12, 1);

    test('splits 604 pages into daily wirds', () {
      final plan = KhatmaPlan(startDate: start, days: 30, progressPage: 0);
      expect(plan.currentWird, 1);
      expect(plan.wirdRange(1).$1, 1);
      expect(plan.wirdRange(30).$2, 604);
    });

    test('reports days behind schedule', () {
      final plan = KhatmaPlan(startDate: start, days: 30, progressPage: 21);
      expect(plan.currentWird, 2);
      expect(plan.daysBehind(DateTime(2026, 12, 4)), 2);
      expect(plan.daysBehind(DateTime(2026, 12, 2)), 0);
    });

    test('completion', () {
      final plan = KhatmaPlan(startDate: start, days: 10, progressPage: 604);
      expect(plan.isComplete, isTrue);
      expect(plan.daysBehind(DateTime(2027, 1, 1)), 0);
    });
  });

  group('TasbihMatcher', () {
    test('counts repeated phrases with or without diacritics', () {
      final subhan = TasbihMatcher.adhkar.first;
      expect(
        TasbihMatcher.countIn('سبحان الله سبحان الله سُبْحَانَ اللَّه', subhan),
        3,
      );
      final takbir = TasbihMatcher.adhkar[2];
      expect(TasbihMatcher.countIn('الله أكبر الله اكبر', takbir), 2);
      final tahlil = TasbihMatcher.adhkar[3];
      expect(TasbihMatcher.countIn('لا إله إلا الله', tahlil), 1);
    });
  });

  group('PrayerService', () {
    test('Makkah prayer times are ordered and next prayer is upcoming', () {
      final now = DateTime(2026, 12, 13, 10);
      final day = PrayerService.today(SavedLocation.makkah, now);
      expect(day.slots, hasLength(6));
      for (var i = 1; i < day.slots.length; i++) {
        expect(day.slots[i].time.isAfter(day.slots[i - 1].time), isTrue);
      }
      expect(day.next.time.isAfter(now), isTrue);
    });

    test('qibla bearing from Riyadh is roughly west', () {
      const riyadh = SavedLocation(
        latitude: 24.7136,
        longitude: 46.6753,
        label: 'الرياض',
        isDefault: false,
      );
      final bearing = PrayerService.qiblaBearing(riyadh);
      expect(bearing, inInclusiveRange(240, 250));
    });

    test('hijri date formats in Arabic', () {
      expect(PrayerService.hijriLong(DateTime(2026, 12, 13)), contains('هـ'));
    });
  });
}
