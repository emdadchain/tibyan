# هيكل مشروع تِبيان

```
tibyan/
├── pubspec.yaml
├── analysis_options.yaml
├── android/                         ← إذن الإنترنت واسم التطبيق تِبيان
├── ios/                             ← اسم العرض تِبيان واللغة العربية
├── test/arabic_utils_test.dart      ← اختبارات الأرقام والبحث والنماذج
├── assets/
│   └── google_fonts/
│       ├── Amiri-Regular.ttf        ← خط Amiri مضمّن (يعمل بدون إنترنت)
│       ├── Amiri-Bold.ttf
│       └── OFL.txt                  ← رخصة الخط
└── lib/
    ├── main.dart                    ← نقطة البداية، RTL، الثيمات، تهيئة التخزين  ✓
    ├── core/
    │   ├── theme.dart               ← الألوان والثيم النهاري/الليلي وأنماط نص المصحف  ✓
    │   ├── app_settings.dart        ← الوضع الليلي، حجم الخط (18–42)، فاصل القراءة  ✓
    │   ├── app_scope.dart           ← توفير الخدمات لكل الشاشات  ✓
    │   └── arabic_utils.dart        ← الأرقام المشرقية وأقواس ﴿١﴾ والبحث  ✓
    ├── models/
    │   └── quran_models.dart        ← Chapter, Verse, Tafsir, ChapterAudio, ReadingBookmark  ✓
    ├── services/
    │   ├── api_service.dart         ← Quran.com v4 مع Offline First  ✓
    │   └── cache_service.dart       ← التخزين المحلي عبر Hive  ✓
    ├── screens/
    │   ├── home_screen.dart         ← الفهرس + البحث + بطاقة متابعة القراءة  ✓
    │   └── surah_screen.dart        ← شاشة المصحف  ✓
    └── widgets/
        ├── surah_number_frame.dart  ← إطار رقم السورة الزخرفي  ✓
        ├── verse_action_sheet.dart  ← التفسير + الفاصل + النسخ + المشاركة  ✓
        └── audio_player_bar.dart    ← مشغل التلاوة  ✓
```

## مصادر البيانات (تم التحقق منها)
| الغرض | الرابط | ملاحظات |
|---|---|---|
| السور | `/chapters?language=ar` | `name_arabic`, `revelation_place` (makkah/madinah), `verses_count` |
| الآيات | `/quran/verses/uthmani?chapter_number={id}` | `verse_key`, `text_uthmani` |
| التفسير | `/tafsirs/16/by_ayah/{verse_key}` | المعرّف 16 = التفسير الميسر، النص قد يحتوي HTML ويُنظَّف |
| التلاوة | `/chapter_recitations/7/{id}` | المعرّف 7 = مشاري العفاسي، يعيد `audio_file.audio_url` (mp3) |

## المتطلبات
- Flutter 3.47 أو أحدث (تم الفحص على 3.50.3 المستقر بنتيجة `flutter analyze`: لا أخطاء).
- منذ Flutter 3.47 أصبحت مكتبات الواجهة حزماً منفصلة، لذلك يستورد المشروع
  `package:material_ui/material_ui.dart` بدلاً من `package:flutter/material.dart`.

## التشغيل
```bash
cd tibyan
flutter pub get
flutter run
```

## قبل النشر على المتاجر
- غيّر معرّف الحزمة `com.emdadchain.tibyan` في `android/app/build.gradle.kts` وفي Xcode إلى معرّفك.
- أضف أيقونة التطبيق (مثلاً عبر حزمة `flutter_launcher_icons`).
- أنشئ مفتاح التوقيع لـ Android واضبط `signingConfigs` للإصدار.
- `flutter build appbundle` لـ Google Play و `flutter build ipa` لـ App Store.
- خط Amiri مرخّص بـ SIL OFL (الملف `assets/google_fonts/OFL.txt`) ويُسمح بتضمينه.
