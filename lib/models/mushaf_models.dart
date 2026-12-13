/// نماذج صفحات المصحف (مصحف المدينة النبوية - 604 صفحة، 15 سطراً).
library;

/// كلمة واحدة بخط مجمع الملك فهد (QCF V2).
class MushafWord {
  const MushafWord({
    required this.code,
    required this.verseKey,
    required this.isVerseEnd,
  });

  /// رمز الكلمة في خط الصفحة (code_v2).
  final String code;
  final String verseKey;

  /// `true` لعلامة نهاية الآية ﴿١﴾.
  final bool isVerseEnd;

  factory MushafWord.fromJson(Map<String, dynamic> json) {
    return MushafWord(
      code: json['c'] as String,
      verseKey: json['k'] as String,
      isVerseEnd: (json['e'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'c': code,
    'k': verseKey,
    'e': isVerseEnd,
  };
}

enum MushafLineType { text, surahHeader, bismillah, empty }

/// سطر من أسطر الصفحة.
class MushafLine {
  const MushafLine({
    required this.number,
    required this.type,
    this.words = const <MushafWord>[],
    this.chapterId,
  });

  final int number;
  final MushafLineType type;
  final List<MushafWord> words;

  /// رقم السورة لسطر الترويسة.
  final int? chapterId;

  factory MushafLine.fromJson(Map<String, dynamic> json) {
    return MushafLine(
      number: (json['n'] as num).toInt(),
      type: MushafLineType.values.byName(json['t'] as String),
      words: ((json['w'] as List<dynamic>?) ?? <dynamic>[])
          .cast<Map<String, dynamic>>()
          .map(MushafWord.fromJson)
          .toList(),
      chapterId: (json['s'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'n': number,
    't': type.name,
    if (words.isNotEmpty) 'w': words.map((word) => word.toJson()).toList(),
    if (chapterId != null) 's': chapterId,
  };
}

/// صفحة كاملة من المصحف.
class MushafPageData {
  const MushafPageData({
    required this.pageNumber,
    required this.juzNumber,
    required this.chapterIds,
    required this.lines,
  });

  static const int totalPages = 604;

  final int pageNumber;
  final int juzNumber;

  /// السور الظاهرة في الصفحة بالترتيب.
  final List<int> chapterIds;
  final List<MushafLine> lines;

  /// الصفحتان الأولى والثانية مزخرفتان وأسطرهما في الوسط.
  bool get isOpeningPage => pageNumber <= 2;

  /// مفاتيح الآيات بالترتيب كما تظهر في الصفحة.
  List<String> get verseKeys {
    final keys = <String>[];
    for (final line in lines) {
      for (final word in line.words) {
        if (keys.isEmpty || keys.last != word.verseKey) {
          if (!keys.contains(word.verseKey)) {
            keys.add(word.verseKey);
          }
        }
      }
    }
    return keys;
  }

  factory MushafPageData.fromJson(Map<String, dynamic> json) {
    return MushafPageData(
      pageNumber: (json['p'] as num).toInt(),
      juzNumber: (json['j'] as num).toInt(),
      chapterIds: (json['c'] as List<dynamic>)
          .map((id) => (id as num).toInt())
          .toList(),
      lines: (json['l'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(MushafLine.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'p': pageNumber,
    'j': juzNumber,
    'c': chapterIds,
    'l': lines.map((line) => line.toJson()).toList(),
  };

  /// يبني الصفحة من البيانات المضمّنة في التطبيق، وصيغتها:
  /// `{"p": رقم, "j": الجزء, "v": [[مفتاح_الآية, [[السطر, النص, نهاية؟]...]]...]}`
  factory MushafPageData.fromBundled(Map<String, dynamic> json) {
    final verses = <Map<String, dynamic>>[
      for (final verse in json['v'] as List<dynamic>)
        <String, dynamic>{
          'verse_key': (verse as List<dynamic>)[0],
          'juz_number': json['j'],
          'words': <Map<String, dynamic>>[
            for (final word in verse[1] as List<dynamic>)
              <String, dynamic>{
                'line_number': (word as List<dynamic>)[0],
                'text_qpc_hafs': word[1],
                'char_type_name': word[2] == 1 ? 'end' : 'word',
              },
          ],
        },
    ];
    return MushafPageData.fromApiVerses((json['p'] as num).toInt(), verses);
  }

  /// يبني الصفحة من استجابة `verses/by_page` في واجهة Quran.com.
  ///
  /// الأسطر التي لا تحتوي كلمات قبل بداية سورة تُملأ بترويسة السورة
  /// ثم البسملة (عدا الفاتحة والتوبة).
  factory MushafPageData.fromApiVerses(
    int pageNumber,
    List<Map<String, dynamic>> verses,
  ) {
    final linesCount = pageNumber <= 2 ? 8 : 15;
    final wordsByLine = <int, List<MushafWord>>{};
    final chapterIds = <int>[];
    final chapterFirstLine = <int, int>{};
    var juz = 1;

    for (final verse in verses) {
      final verseKey = verse['verse_key'] as String;
      final chapterId = int.parse(verseKey.split(':').first);
      final verseNumber = int.parse(verseKey.split(':').last);
      juz = (verse['juz_number'] as num?)?.toInt() ?? juz;
      if (!chapterIds.contains(chapterId)) {
        chapterIds.add(chapterId);
      }
      final words = (verse['words'] as List<dynamic>? ?? <dynamic>[])
          .cast<Map<String, dynamic>>();
      for (final word in words) {
        final line = (word['line_number'] as num).toInt();
        final type = word['char_type_name'] as String?;
        if (type != 'word' && type != 'end') {
          continue;
        }
        (wordsByLine[line] ??= <MushafWord>[]).add(
          MushafWord(
            code:
                (word['code_v2'] as String?) ??
                (word['text_qpc_hafs'] as String?) ??
                '',
            verseKey: verseKey,
            isVerseEnd: type == 'end',
          ),
        );
        if (verseNumber == 1) {
          chapterFirstLine.putIfAbsent(chapterId, () => line);
        }
      }
    }

    final special = <int, MushafLine>{};
    chapterFirstLine.forEach((chapterId, firstLine) {
      final hasBismillah = chapterId != 1 && chapterId != 9;
      final headerLine = hasBismillah ? firstLine - 2 : firstLine - 1;
      if (headerLine >= 1) {
        special[headerLine] = MushafLine(
          number: headerLine,
          type: MushafLineType.surahHeader,
          chapterId: chapterId,
        );
      }
      if (hasBismillah && firstLine - 1 >= 1) {
        special[firstLine - 1] = MushafLine(
          number: firstLine - 1,
          type: MushafLineType.bismillah,
          chapterId: chapterId,
        );
      }
    });

    // سورة تبدأ في أول الصفحة التالية وترويستها (وبسملتها) في آخر هذه الصفحة.
    if (pageNumber > 2 && wordsByLine.isNotEmpty && chapterIds.isNotEmpty) {
      final lastTextLine = wordsByLine.keys.reduce((a, b) => a > b ? a : b);
      final nextChapter = chapterIds.last + 1;
      final trailing = linesCount - lastTextLine;
      if (nextChapter <= 114 &&
          trailing > 0 &&
          !special.containsKey(linesCount)) {
        final hasBismillah = nextChapter != 9;
        if (hasBismillah && trailing >= 2) {
          special[linesCount - 1] = MushafLine(
            number: linesCount - 1,
            type: MushafLineType.surahHeader,
            chapterId: nextChapter,
          );
          special[linesCount] = MushafLine(
            number: linesCount,
            type: MushafLineType.bismillah,
            chapterId: nextChapter,
          );
        } else {
          special[linesCount] = MushafLine(
            number: linesCount,
            type: MushafLineType.surahHeader,
            chapterId: nextChapter,
          );
        }
      }
    }

    final lines = <MushafLine>[
      for (var number = 1; number <= linesCount; number++)
        if (wordsByLine[number]?.isNotEmpty ?? false)
          MushafLine(
            number: number,
            type: MushafLineType.text,
            words: wordsByLine[number]!,
          )
        else
          special[number] ??
              MushafLine(number: number, type: MushafLineType.empty),
    ];

    return MushafPageData(
      pageNumber: pageNumber,
      juzNumber: juz,
      chapterIds: chapterIds,
      lines: lines,
    );
  }
}
