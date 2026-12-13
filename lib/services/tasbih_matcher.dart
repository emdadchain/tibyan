/// ذكر تعدّه السبحة الصوتية، مع الأنماط التي تطابقه في النص المُتعرَّف عليه.
class TasbihDhikr {
  const TasbihDhikr({
    required this.label,
    required this.patterns,
    required this.phrase,
  });

  final String label;

  /// العبارة كما تُرسل لمحرّك التعرّف على الكلام لتحسين الدقة.
  final String phrase;

  /// أنماط بعد التطبيع؛ كل تطابق يُحتسب تسبيحة.
  final List<String> patterns;
}

/// مطابقة الكلام المنطوق مع الذكر المختار وعدّ مرات تكراره.
abstract final class TasbihMatcher {
  static const List<TasbihDhikr> adhkar = <TasbihDhikr>[
    TasbihDhikr(
      label: 'سُبْحَانَ اللَّه',
      phrase: 'سبحان الله',
      patterns: <String>['سبحان'],
    ),
    TasbihDhikr(
      label: 'الْحَمْدُ لِلَّه',
      phrase: 'الحمد لله',
      patterns: <String>['حمد'],
    ),
    TasbihDhikr(
      label: 'اللَّهُ أَكْبَر',
      phrase: 'الله أكبر',
      patterns: <String>['اكبر'],
    ),
    TasbihDhikr(
      label: 'لَا إِلَهَ إِلَّا اللَّه',
      phrase: 'لا إله إلا الله',
      patterns: <String>['لا اله الا'],
    ),
    TasbihDhikr(
      label: 'أَسْتَغْفِرُ اللَّه',
      phrase: 'أستغفر الله',
      patterns: <String>['استغفر'],
    ),
    TasbihDhikr(
      label: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّد',
      phrase: 'اللهم صل على محمد',
      patterns: <String>['صل علي محمد', 'صلي علي محمد'],
    ),
  ];

  /// يطبّع النص: حذف التشكيل، وتوحيد الهمزات والياء والتاء المربوطة.
  static String normalize(String input) {
    var text = input.replaceAll(
      RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'),
      '',
    );
    text = text
        .replaceAll(RegExp('[إأآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll(RegExp(r'[^ء-ي\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return text;
  }

  /// عدد مرات ورود الذكر في النص المنطوق.
  static int countIn(String spoken, TasbihDhikr dhikr) {
    final text = normalize(spoken);
    var best = 0;
    for (final pattern in dhikr.patterns) {
      final count = RegExp(RegExp.escape(pattern)).allMatches(text).length;
      if (count > best) {
        best = count;
      }
    }
    return best;
  }
}
