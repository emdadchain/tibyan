import 'dart:convert';
import 'dart:io' show GZipCodec;

import 'package:flutter/services.dart';

import '../models/mushaf_models.dart';
import '../models/quran_models.dart';

/// بيانات المصحف المضمّنة داخل التطبيق ليعمل كاملاً بدون إنترنت:
/// فهرس السور، وصفحات مصحف المدينة الـ604، ونص الآيات، والتفسير الميسر.
///
/// الملفات تُولَّد بالسكربت `tool/generate_quran_data.py` وتُحمَّل
/// عند أول حاجة إليها فقط.
class QuranDataService {
  QuranDataService({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const String _dir = 'assets/data/quran';

  final AssetBundle _bundle;

  Future<List<Chapter>>? _chapters;
  Future<List<Map<String, dynamic>>>? _pages;
  Future<Map<String, int>>? _versePages;
  Future<Map<String, dynamic>>? _verses;
  Future<Map<String, dynamic>>? _tafsir;

  final Map<int, MushafPageData> _pageCache = <int, MushafPageData>{};

  Future<Object?> _loadGz(String name) async {
    final data = await _bundle.load('$_dir/$name');
    final bytes = GZipCodec().decode(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    return jsonDecode(utf8.decode(bytes));
  }

  Future<List<Chapter>> chapters() => _chapters ??= () async {
    final raw = await _bundle.loadString('$_dir/chapters.json');
    return (jsonDecode(raw) as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(Chapter.fromJson)
        .toList();
  }();

  Future<List<Map<String, dynamic>>> _allPages() => _pages ??= () async {
    final raw = await _loadGz('pages.json.gz');
    return (raw! as List<dynamic>).cast<Map<String, dynamic>>();
  }();

  /// صفحة من المصحف (١ إلى ٦٠٤) جاهزة للعرض.
  Future<MushafPageData> page(int pageNumber) async {
    final cached = _pageCache[pageNumber];
    if (cached != null) {
      return cached;
    }
    final pages = await _allPages();
    final page = MushafPageData.fromBundled(pages[pageNumber - 1]);
    _pageCache[pageNumber] = page;
    return page;
  }

  /// رقم الصفحة التي تقع فيها الآية.
  Future<int?> pageOfVerse(String verseKey) async {
    final index = await (_versePages ??= () async {
      final pages = await _allPages();
      final map = <String, int>{};
      for (final page in pages) {
        final number = (page['p'] as num).toInt();
        for (final verse in page['v'] as List<dynamic>) {
          map[(verse as List<dynamic>).first as String] = number;
        }
      }
      return map;
    }());
    return index[verseKey];
  }

  /// آيات السورة بالرسم العثماني.
  Future<List<Verse>> verses(int chapterId, int versesCount) async {
    final all = await (_verses ??= () async {
      return (await _loadGz('verses.json.gz'))! as Map<String, dynamic>;
    }());
    return <Verse>[
      for (var n = 1; n <= versesCount; n++)
        if (all['$chapterId:$n'] case final String text)
          Verse(id: n, verseKey: '$chapterId:$n', textUthmani: text),
    ];
  }

  /// نص التفسير الميسر للآية، أو `null` إن لم يوجد.
  ///
  /// بعض الآيات المتتالية يجمعها التفسير الميسر في موضع واحد يُحفظ تحت
  /// أولها، فإن لم يوجد نص للآية يُعاد تفسير أقرب آية قبلها في السورة.
  Future<String?> tafsir(String verseKey) async {
    final all = await (_tafsir ??= () async {
      return (await _loadGz('tafsir_muyassar.json.gz'))!
          as Map<String, dynamic>;
    }());
    final parts = verseKey.split(':');
    final chapter = parts.first;
    for (var n = int.parse(parts.last); n >= 1; n--) {
      final text = all['$chapter:$n'];
      if (text is String && text.isNotEmpty) {
        return text;
      }
    }
    return null;
  }
}
