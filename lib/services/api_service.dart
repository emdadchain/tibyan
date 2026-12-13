import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/mushaf_models.dart';
import '../models/quran_models.dart';
import 'cache_service.dart';

/// خطأ مفهوم للمستخدم يُعرض رسالته بالعربية مباشرة في الواجهة.
class ApiException implements Exception {
  const ApiException(this.message, {this.isOffline = false});

  final String message;

  /// `true` إذا كان سبب الخطأ انقطاع الاتصال بالإنترنت.
  final bool isOffline;

  @override
  String toString() => message;
}

/// خدمة الاتصال بواجهة Quran.com v4 مع تخزين محلي (Offline First).
///
/// القاعدة في كل الدوال: إن وُجدت البيانات محلياً تُعاد فوراً، وإلا تُجلب
/// من الإنترنت ثم تُحفظ لتعمل بدون اتصال في المرات القادمة.
class ApiService {
  ApiService(this._cache, {http.Client? client})
    : _client = client ?? http.Client();

  static const String baseUrl = 'https://api.quran.com/api/v4';

  /// التفسير الميسر (ar-tafsir-muyassar).
  static const int tafsirMuyassarId = 16;

  /// الشيخ مشاري راشد العفاسي (مرتل).
  static const int recitationAlafasyId = 7;

  static const Duration _timeout = Duration(seconds: 20);

  static const String _chaptersKey = 'chapters_ar';

  final CacheService _cache;
  final http.Client _client;

  static String _versesKey(int chapterId) => 'verses_uthmani_$chapterId';

  static String _tafsirKey(String verseKey) =>
      'tafsir_${tafsirMuyassarId}_$verseKey';

  static String _audioKey(int chapterId) =>
      'audio_${recitationAlafasyId}_$chapterId';

  static String _pageKey(int pageNumber) => 'mushaf_v2_page_$pageNumber';

  // ---------------------------------------------------------------------------
  // السور
  // ---------------------------------------------------------------------------

  /// قائمة السور الـ 114.
  ///
  /// [forceRefresh] يتجاوز التخزين المحلي ويجلب نسخة جديدة، وعند فشل الشبكة
  /// يعود إلى النسخة المحلية إن وُجدت.
  Future<List<Chapter>> getChapters({bool forceRefresh = false}) async {
    final cached = _readList(_chaptersKey, Chapter.fromJson);
    // النسخ القديمة من التخزين لا تحتوي أرقام الصفحات، فتُحدَّث عند الاتصال.
    final cacheIsComplete =
        cached != null && cached.every((chapter) => chapter.startPage != null);
    if (cached != null && cacheIsComplete && !forceRefresh) {
      return cached;
    }

    try {
      final data = await _getJson('/chapters', {'language': 'ar'});
      final rawList = (data['chapters'] as List<dynamic>? ?? <dynamic>[])
          .cast<Map<String, dynamic>>();
      final chapters = rawList.map(Chapter.fromJson).toList()
        ..sort((a, b) => a.id.compareTo(b.id));

      if (chapters.isEmpty) {
        throw const ApiException('لم يتم العثور على قائمة السور.');
      }

      await _cache.writeJson(
        _chaptersKey,
        chapters.map((chapter) => chapter.toJson()).toList(),
      );
      return chapters;
    } on ApiException {
      if (cached != null) {
        return cached;
      }
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // الآيات
  // ---------------------------------------------------------------------------

  /// آيات السورة بالرسم العثماني مرتبة حسب رقم الآية.
  Future<List<Verse>> getVerses(
    int chapterId, {
    bool forceRefresh = false,
  }) async {
    _validateChapterId(chapterId);

    final cacheKey = _versesKey(chapterId);
    final cached = _readList(cacheKey, Verse.fromJson);
    if (cached != null && !forceRefresh) {
      return cached;
    }

    try {
      final data = await _getJson('/quran/verses/uthmani', {
        'chapter_number': '$chapterId',
      });
      final rawList = (data['verses'] as List<dynamic>? ?? <dynamic>[])
          .cast<Map<String, dynamic>>();
      final verses = rawList.map(Verse.fromJson).toList()
        ..sort((a, b) => a.verseNumber.compareTo(b.verseNumber));

      if (verses.isEmpty) {
        throw const ApiException('لم يتم العثور على آيات هذه السورة.');
      }

      await _cache.writeJson(
        cacheKey,
        verses.map((verse) => verse.toJson()).toList(),
      );
      return verses;
    } on ApiException {
      if (cached != null) {
        return cached;
      }
      rethrow;
    }
  }

  /// هل السورة محفوظة محلياً وجاهزة للقراءة بدون إنترنت؟
  bool isChapterCached(int chapterId) => _cache.contains(_versesKey(chapterId));

  // ---------------------------------------------------------------------------
  // التفسير
  // ---------------------------------------------------------------------------

  /// التفسير الميسر للآية، مثال: `getTafsir('2:255')`.
  Future<Tafsir> getTafsir(String verseKey) async {
    final cacheKey = _tafsirKey(verseKey);
    final cached = _cache.readJson(cacheKey);
    if (cached is Map<String, dynamic>) {
      return Tafsir.fromJson(cached);
    }

    final data = await _getJson('/tafsirs/$tafsirMuyassarId/by_ayah/$verseKey');
    final tafsirJson = data['tafsir'];
    if (tafsirJson is! Map<String, dynamic>) {
      throw const ApiException('التفسير غير متاح لهذه الآية حالياً.');
    }

    final cleanText = cleanHtml((tafsirJson['text'] as String?) ?? '');
    if (cleanText.isEmpty) {
      throw const ApiException('التفسير غير متاح لهذه الآية حالياً.');
    }

    final tafsir = Tafsir(
      verseKey: verseKey,
      resourceName: 'التفسير الميسر',
      text: cleanText,
    );
    await _cache.writeJson(cacheKey, tafsir.toJson());
    return tafsir;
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

  /// صفحة من مصحف المدينة (1 إلى 604) مع رموز كلمات خط المجمع وأرقام أسطرها.
  Future<MushafPageData> getMushafPage(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > MushafPageData.totalPages) {
      throw ApiException('رقم الصفحة غير صحيح: $pageNumber');
    }
    final cacheKey = _pageKey(pageNumber);
    final cached = _cache.readJson(cacheKey);
    if (cached is Map<String, dynamic>) {
      try {
        return MushafPageData.fromJson(cached);
      } on Object {
        await _cache.remove(cacheKey);
      }
    }

    final verses = <Map<String, dynamic>>[];
    int? nextPage = 1;
    while (nextPage != null) {
      final data = await _getJson('/verses/by_page/$pageNumber', {
        'words': 'true',
        'word_fields': 'code_v2,line_number',
        'per_page': '50',
        'page': '$nextPage',
      });
      verses.addAll(
        (data['verses'] as List<dynamic>? ?? <dynamic>[])
            .cast<Map<String, dynamic>>(),
      );
      final pagination = data['pagination'];
      nextPage = pagination is Map<String, dynamic>
          ? (pagination['next_page'] as num?)?.toInt()
          : null;
    }

    if (verses.isEmpty) {
      throw const ApiException('تعذر تحميل هذه الصفحة.');
    }

    final page = MushafPageData.fromApiVerses(pageNumber, verses);
    await _cache.writeJson(cacheKey, page.toJson());
    return page;
  }

  /// هل الصفحة محفوظة محلياً؟
  bool isMushafPageCached(int pageNumber) =>
      _cache.contains(_pageKey(pageNumber));

  /// رقم الصفحة التي تقع فيها الآية، مثال: `getVersePage('2:255')`.
  Future<int> getVersePage(String verseKey) async {
    final cacheKey = 'verse_page_$verseKey';
    final cached = _cache.readJson(cacheKey);
    if (cached is num) {
      return cached.toInt();
    }
    final data = await _getJson('/verses/by_key/$verseKey');
    final verse = data['verse'];
    final page = verse is Map<String, dynamic>
        ? (verse['page_number'] as num?)?.toInt()
        : null;
    if (page == null) {
      throw const ApiException('تعذر تحديد صفحة الآية.');
    }
    await _cache.writeJson(cacheKey, page);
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
