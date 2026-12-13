/// نماذج البيانات الخاصة بتطبيق تِبيان.
///
/// كل نموذج يدعم التحويل من وإلى JSON حتى يمكن تخزينه محلياً
/// والعمل بدون اتصال بالإنترنت.
library;

/// سورة من سور القرآن الكريم كما تعيدها واجهة quran.com v4.
class Chapter {
  const Chapter({
    required this.id,
    required this.nameArabic,
    required this.nameSimple,
    required this.revelationPlace,
    required this.versesCount,
    required this.bismillahPre,
    this.startPage,
  });

  final int id;
  final String nameArabic;
  final String nameSimple;

  /// القيمة الأصلية من الواجهة: `makkah` أو `madinah`.
  final String revelationPlace;
  final int versesCount;
  final bool bismillahPre;

  /// رقم صفحة بداية السورة في مصحف المدينة.
  final int? startPage;

  bool get isMakki => revelationPlace.toLowerCase() == 'makkah';

  /// نوع السورة بالعربية.
  String get revelationLabel => isMakki ? 'مكية' : 'مدنية';

  /// تُعرض البسملة في بداية كل سورة عدا الفاتحة (1) والتوبة (9).
  bool get showsBismillah => id != 1 && id != 9;

  factory Chapter.fromJson(Map<String, dynamic> json) {
    return Chapter(
      id: (json['id'] as num).toInt(),
      nameArabic: (json['name_arabic'] as String?) ?? '',
      nameSimple: (json['name_simple'] as String?) ?? '',
      revelationPlace: (json['revelation_place'] as String?) ?? 'makkah',
      versesCount: (json['verses_count'] as num?)?.toInt() ?? 0,
      bismillahPre: (json['bismillah_pre'] as bool?) ?? false,
      startPage: _firstPage(json['pages']),
    );
  }

  static int? _firstPage(Object? pages) {
    if (pages is List && pages.isNotEmpty && pages.first is num) {
      return (pages.first as num).toInt();
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name_arabic': nameArabic,
      'name_simple': nameSimple,
      'revelation_place': revelationPlace,
      'verses_count': versesCount,
      'bismillah_pre': bismillahPre,
      if (startPage != null) 'pages': <int>[startPage!],
    };
  }
}

/// آية بالرسم العثماني.
class Verse {
  const Verse({
    required this.id,
    required this.verseKey,
    required this.textUthmani,
  });

  final int id;

  /// مفتاح الآية بصيغة `رقم_السورة:رقم_الآية` مثل `2:255`.
  final String verseKey;
  final String textUthmani;

  int get chapterId => int.parse(verseKey.split(':').first);

  int get verseNumber => int.parse(verseKey.split(':').last);

  factory Verse.fromJson(Map<String, dynamic> json) {
    return Verse(
      id: (json['id'] as num).toInt(),
      verseKey: json['verse_key'] as String,
      textUthmani: (json['text_uthmani'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'verse_key': verseKey,
      'text_uthmani': textUthmani,
    };
  }
}

/// تفسير آية واحدة.
class Tafsir {
  const Tafsir({
    required this.verseKey,
    required this.resourceName,
    required this.text,
  });

  final String verseKey;
  final String resourceName;

  /// نص التفسير بعد تنظيفه من وسوم HTML.
  final String text;

  factory Tafsir.fromJson(Map<String, dynamic> json) {
    return Tafsir(
      verseKey: json['verse_key'] as String,
      resourceName: (json['resource_name'] as String?) ?? '',
      text: (json['text'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'verse_key': verseKey,
      'resource_name': resourceName,
      'text': text,
    };
  }
}

/// ملف التلاوة الصوتية لسورة كاملة.
class ChapterAudio {
  const ChapterAudio({
    required this.chapterId,
    required this.audioUrl,
    required this.fileSize,
  });

  final int chapterId;
  final String audioUrl;
  final double fileSize;

  factory ChapterAudio.fromJson(Map<String, dynamic> json) {
    return ChapterAudio(
      chapterId: (json['chapter_id'] as num).toInt(),
      audioUrl: json['audio_url'] as String,
      fileSize: (json['file_size'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'chapter_id': chapterId,
      'audio_url': audioUrl,
      'file_size': fileSize,
    };
  }
}

/// فاصل القراءة: آخر سورة وآية حفظها المستخدم.
class ReadingBookmark {
  const ReadingBookmark({
    required this.chapterId,
    required this.chapterName,
    required this.verseNumber,
    required this.savedAt,
    this.pageNumber,
  });

  final int chapterId;
  final String chapterName;
  final int verseNumber;
  final DateTime savedAt;

  /// صفحة الآية في المصحف (قد تكون غير معروفة في الفواصل القديمة).
  final int? pageNumber;

  String get verseKey => '$chapterId:$verseNumber';

  factory ReadingBookmark.fromJson(Map<String, dynamic> json) {
    return ReadingBookmark(
      chapterId: (json['chapter_id'] as num).toInt(),
      chapterName: (json['chapter_name'] as String?) ?? '',
      verseNumber: (json['verse_number'] as num).toInt(),
      savedAt:
          DateTime.tryParse((json['saved_at'] as String?) ?? '') ??
          DateTime.now(),
      pageNumber: (json['page_number'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'chapter_id': chapterId,
      'chapter_name': chapterName,
      'verse_number': verseNumber,
      'saved_at': savedAt.toIso8601String(),
      if (pageNumber != null) 'page_number': pageNumber,
    };
  }
}
