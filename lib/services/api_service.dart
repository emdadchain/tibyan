import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/mushaf_models.dart';
import '../models/quran_models.dart';
import 'cache_service.dart';
import 'quran_data_service.dart';

/// خطأ مفهوم للمستخدم يُعرض رسالته بالعربية مباشرة في الواجهة.
class ApiException implements Exception {
  const ApiException(this.message, {this.isOffline = false});

  final String message;

  /// `true` إذا كان سبب الخطأ انقطاع الاتصال بالإنترنت.
  final bool isOffline;

  @override
  String toString() => message;
}

/// مصدر بيانات التطبيق.
///
/// المصحف والفهرس والتفسير مضمّنة داخل التطبيق ([QuranDataService]) فتعمل
/// بدون إنترنت. التلاوة الصوتية وحدها تُجلب من واجهة Quran.com v4.
class ApiService {
  ApiService(this._cache, {http.Client? client, QuranDataService? data})
    : _client = client ?? http.Client(),
      _data = data ?? QuranDataService();

  static const String baseUrl = 'https://api.quran.com/api/v4';

  /// التفسير الميسر (ar-tafsir-muyassar).
  static const int tafsirMuyassarId = 16;

  /// الشيخ مشاري راشد العفاسي (مرتل).
  static const int recitationAlafasyId = 7;

  static const Duration _timeout = Duration(seconds: 20);

  static const String _chaptersKey = 'chapters_ar';

  final CacheService _cache;
  final http.Client _client;
  final QuranDataService _data;

  static String _audioKey(int chapterId) =>
      'audio_${recitationAlafasyId}_$chapterId';

  // ---------------------------------------------------------------------------
  // السور
  // ---------------------------------------------------------------------------

  /// قائمة السور الـ 114 (مضمّنة في التطبيق).
  Future<List<Chapter>> getChapters({bool forceRefresh = false}) async {
    try {
      final chapters = await _data.chapters();
      if (chapters.isNotEmpty) {
        return chapters;
      }
    } on Exception {
      // نعود إلى النسخة المحفوظة القديمة إن وُجدت.
    }
    final cached = _readList(_chaptersKey, Chapter.fromJson);
    if (cached != null) {
      return cached;
    }
    throw const ApiException('تعذّر قراءة فهرس السور.');
  }

  // ---------------------------------------------------------------------------
  // الآيات
  // ---------------------------------------------------------------------------

  /// آيات السورة بالرسم العثماني مرتبة حسب رقم الآية (مضمّنة).
  Future<List<Verse>> getVerses(
    int chapterId, {
    bool forceRefresh = false,
  }) async {
    _validateChapterId(chapterId);
    final chapters = await getChapters();
    final chapter = chapters.firstWhere((c) => c.id == chapterId);
    final verses = await _data.verses(chapterId, chapter.versesCount);
    if (verses.isEmpty) {
      throw const ApiException('لم يتم العثور على آيات هذه السورة.');
    }
    return verses;
  }

  /// كل السور متاحة بدون إنترنت لأنها مضمّنة في التطبيق.
  bool isChapterCached(int chapterId) => true;

  // ---------------------------------------------------------------------------
  // التفسير
  // ---------------------------------------------------------------------------

  /// التفسير الميسر للآية (مضمّن)، مثال: `getTafsir('2:255')`.
  Future<Tafsir> getTafsir(String verseKey) async {
    final text = await _data.tafsir(verseKey);
    if (text == null) {
      throw const ApiException('التفسير غير متاح لهذه الآية.');
    }
    return Tafsir(
      verseKey: verseKey,
      resourceName: 'التفسير الميسر',
      text: text,
    );
  }

  // ---------------------------------------------------------------------------
  // التلاوة الصوتية
  // ---------------------------------------------------------------------------

  /// رابط ملف تلاوة السورة كاملة بصوت الشيخ مشاري العفاسي.
  Future<ChapterAudio> getChapterAudio(int chapterId) async {
    _validateChapterId(chapterId);

    final cacheKey = _audioKey(chapterId);
    final cached = _cache.readJson(cacheKey);
    if (cached is Map<String, dynamic>) {
      return ChapterAudio.fromJson(cached);
    }

    final data = await _getJson(
      '/chapter_recitations/$recitationAlafasyId/$chapterId',
    );
    final audioJson = data['audio_file'];
    if (audioJson is! Map<String, dynamic> ||
        (audioJson['audio_url'] as String?)?.isNotEmpty != true) {
      throw const ApiException('التلاوة غير متاحة لهذه السورة حالياً.');
    }

    final audio = ChapterAudio.fromJson(audioJson);
    await _cache.writeJson(cacheKey, audio.toJson());
    return audio;
  }

  // ---------------------------------------------------------------------------
  // صفحات المصحف
  // ---------------------------------------------------------------------------

  /// صفحة من مصحف المدينة (1 إلى 604) بنص مجمع الملك فهد (مضمّنة).
  Future<MushafPageData> getMushafPage(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > MushafPageData.totalPages) {
      throw ApiException('رقم الصفحة غير صحيح: $pageNumber');
    }
    try {
      return await _data.page(pageNumber);
    } on Exception {
      throw const ApiException('تعذر قراءة هذه الصفحة.');
    }
  }

  /// رقم الصفحة التي تقع فيها الآية، مثال: `getVersePage('2:255')`.
  Future<int> getVersePage(String verseKey) async {
    final page = await _data.pageOfVerse(verseKey);
    if (page == null) {
      throw const ApiException('تعذر تحديد صفحة الآية.');
    }
    return page;
  }

  // ---------------------------------------------------------------------------
  // أدوات مساعدة
  // ---------------------------------------------------------------------------

  /// يحذف وسوم HTML والكيانات الشائعة من نص التفسير.
  static String cleanHtml(String html) {
    final withBreaks = html.replaceAll(
      RegExp(r'<\s*(br|/p|/div|/h\d)\s*/?>', caseSensitive: false),
      '\n',
    );
    final noTags = withBreaks.replaceAll(RegExp(r'<[^>]*>'), '');
    final decoded = noTags
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&');
    return decoded
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n\s*\n+'), '\n\n')
        .trim();
  }

  void _validateChapterId(int chapterId) {
    if (chapterId < 1 || chapterId > 114) {
      throw ApiException('رقم السورة غير صحيح: $chapterId');
    }
  }

  List<T>? _readList<T>(
    String key,
    T Function(Map<String, dynamic> json) fromJson,
  ) {
    final cached = _cache.readJson(key);
    if (cached is! List || cached.isEmpty) {
      return null;
    }
    try {
      return cached.cast<Map<String, dynamic>>().map(fromJson).toList();
    } on Object {
      return null;
    }
  }

  Future<Map<String, dynamic>> _getJson(
    String path, [
    Map<String, String>? query,
  ]) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);

    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(_timeout);
    } on SocketException {
      throw const ApiException(
        'لا يوجد اتصال بالإنترنت. تحقق من الاتصال ثم حاول مجدداً.',
        isOffline: true,
      );
    } on TimeoutException {
      throw const ApiException(
        'انتهت مهلة الاتصال بالخادم. حاول مجدداً.',
        isOffline: true,
      );
    } on http.ClientException {
      throw const ApiException(
        'تعذر الاتصال بالخادم. تحقق من الإنترنت ثم حاول مجدداً.',
        isOffline: true,
      );
    }

    if (response.statusCode != 200) {
      throw ApiException(
        'حدث خطأ في الخادم (${response.statusCode}). حاول لاحقاً.',
      );
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      throw const ApiException('استجابة غير متوقعة من الخادم.');
    } on FormatException {
      throw const ApiException('تعذر قراءة البيانات القادمة من الخادم.');
    }
  }

  void dispose() => _client.close();
}
