import 'package:flutter_test/flutter_test.dart';
import 'package:tibyan/core/arabic_utils.dart';
import 'package:tibyan/models/quran_models.dart';
import 'package:tibyan/services/api_service.dart';

void main() {
  group('ArabicUtils', () {
    test('يحوّل الأرقام إلى المشرقية', () {
      expect(ArabicUtils.toArabicDigits(255), '٢٥٥');
      expect(ArabicUtils.toArabicDigits('03:07'), '٠٣:٠٧');
    });

    test('يصنع علامة رقم الآية بين الأقواس القرآنية', () {
      expect(ArabicUtils.verseMarker(1), '﴿١﴾');
    });

    test('يطبّع نص البحث', () {
      expect(ArabicUtils.normalizeForSearch('سورة البقرة'), 'بقره');
      expect(ArabicUtils.normalizeForSearch('بقرة'), 'بقره');
      expect(ArabicUtils.normalizeForSearch('الإخلاص'), 'اخلاص');
      expect(ArabicUtils.normalizeForSearch('١١٤'), '114');
    });
  });

  group('ApiService.cleanHtml', () {
    test('يحذف الوسوم ويفك الكيانات', () {
      expect(
        ApiService.cleanHtml('<p>الله&nbsp;لا إله إلا هو</p><br/>الحي'),
        'الله لا إله إلا هو\n\nالحي',
      );
    });
  });

  group('Chapter', () {
    test('يقرأ بيانات الواجهة ويحدد البسملة والنوع', () {
      final chapter = Chapter.fromJson(<String, dynamic>{
        'id': 9,
        'revelation_place': 'madinah',
        'bismillah_pre': false,
        'name_simple': 'At-Tawbah',
        'name_arabic': 'التوبة',
        'verses_count': 129,
      });
      expect(chapter.revelationLabel, 'مدنية');
      expect(chapter.showsBismillah, isFalse);
      expect(Chapter.fromJson(chapter.toJson()).nameArabic, 'التوبة');
    });

    test('مفتاح الآية يعطي رقم السورة والآية', () {
      const verse = Verse(id: 262, verseKey: '2:255', textUthmani: 'ٱللَّهُ');
      expect(verse.chapterId, 2);
      expect(verse.verseNumber, 255);
    });
  });
}
