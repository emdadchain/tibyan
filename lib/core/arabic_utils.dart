/// أدوات نصية عربية: الأرقام المشرقية، علامة رقم الآية، وتطبيع نص البحث.
abstract final class ArabicUtils {
  static const List<String> _easternDigits = <String>[
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];

  /// البسملة بالرسم العثماني كما تعيدها واجهة Quran.com للآية 1:1.
  static const String bismillah = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ';

  /// يحوّل الأرقام الغربية إلى أرقام عربية مشرقية: `255` ← `٢٥٥`.
  static String toArabicDigits(Object value) {
    final buffer = StringBuffer();
    for (final rune in value.toString().runes) {
      final char = String.fromCharCode(rune);
      final digit = int.tryParse(char);
      buffer.write(digit == null ? char : _easternDigits[digit]);
    }
    return buffer.toString();
  }

  /// يحوّل الأرقام المشرقية والفارسية إلى أرقام غربية: `٢٥٥` ← `255`.
  static String toWesternDigits(String value) {
    final buffer = StringBuffer();
    for (final rune in value.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.write(rune - 0x0660);
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.write(rune - 0x06F0);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  /// رقم الآية داخل الأقواس القرآنية: `﴿١﴾`.
  static String verseMarker(int verseNumber) =>
      '﴿${toArabicDigits(verseNumber)}﴾';

  /// تطبيع النص العربي للبحث: حذف التشكيل والتطويل، وتوحيد الألف والياء
  /// والتاء المربوطة، وحذف كلمة "سورة" وأداة التعريف من البداية.
  static String normalizeForSearch(String input) {
    var text = toWesternDigits(input.trim());

    // التشكيل وعلامات الرسم العثماني والتطويل.
    text = text.replaceAll(
      RegExp('[ؐ-ًؚ-ٰٟۖ-ۭـ]'),
      '',
    );

    text = text
        .replaceAll(RegExp('[إأآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي');

    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    text = text.replaceFirst(RegExp(r'^سوره\s*'), '');
    text = text.replaceFirst(RegExp(r'^ال'), '');
    return text.toLowerCase();
  }
}
