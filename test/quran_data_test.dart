import 'package:flutter_test/flutter_test.dart';
import 'package:tibyan/models/mushaf_models.dart';
import 'package:tibyan/services/quran_data_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final data = QuranDataService();

  test('bundled chapters and pages are complete', () async {
    final chapters = await data.chapters();
    expect(chapters, hasLength(114));
    expect(chapters[1].startPage, 2);

    final page1 = await data.page(1);
    expect(page1.lines.first.type, MushafLineType.surahHeader);
    final page604 = await data.page(604);
    expect(page604.chapterIds, containsAll(<int>[112, 113, 114]));
    for (final p in <int>[2, 3, 50, 300, 582, 603]) {
      final page = await data.page(p);
      expect(page.lines.length, p <= 2 ? 8 : 15, reason: 'page $p');
    }
  });

  test('verse page, text and tafsir are available offline', () async {
    expect(await data.pageOfVerse('2:255'), 42);
    final verses = await data.verses(2, 286);
    expect(verses, hasLength(286));
    expect(await data.tafsir('1:1'), isNotNull);
    // آية مجمعة مع ما قبلها في التفسير الميسر.
    expect(await data.tafsir('26:100'), isNotNull);
  });
}
