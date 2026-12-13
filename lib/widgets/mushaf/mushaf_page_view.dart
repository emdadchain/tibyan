import 'package:material_ui/material_ui.dart';

import '../../core/arabic_utils.dart';
import '../../core/surah_glyphs.dart';
import '../../models/mushaf_models.dart';
import '../../services/mushaf_font_service.dart';
import 'mushaf_ornaments.dart';

/// صفحة واحدة من مصحف المدينة بإطار تبيان.
class MushafPageView extends StatelessWidget {
  const MushafPageView({
    super.key,
    required this.pageNumber,
    required this.data,
    required this.fontReady,
    required this.surahName,
    required this.onVerseTap,
    this.selectedVerseKey,
    this.bookmarkedVerseKey,
    this.errorMessage,
    this.onRetry,
  });

  final int pageNumber;
  final MushafPageData? data;
  final bool fontReady;

  /// اسم السورة في أعلى الصفحة.
  final String surahName;
  final ValueChanged<String> onVerseTap;
  final String? selectedVerseKey;
  final String? bookmarkedVerseKey;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = MushafPalette.of(context);
    final labelStyle = TextStyle(
      fontFamily: 'Amiri',
      fontSize: 15,
      height: 1.2,
      color: palette.ink.withValues(alpha: 0.8),
      decoration: TextDecoration.none,
      fontWeight: FontWeight.w700,
    );

    return ColoredBox(
      color: palette.paper,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
          child: Column(
            children: <Widget>[
              SizedBox(
                height: 26,
                child: Row(
                  textDirection: TextDirection.rtl,
                  children: <Widget>[
                    Text(surahName, style: labelStyle),
                    const Spacer(),
                    Text(
                      data == null
                          ? ''
                          : 'الجزء ${ArabicUtils.toArabicDigits(data!.juzNumber)}',
                      style: labelStyle,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: _buildBody(palette),
                ),
              ),
              const SizedBox(height: 4),
              _PageNumber(pageNumber: pageNumber, palette: palette),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(MushafPalette palette) {
    final page = data;
    if (errorMessage != null && (page == null || !fontReady)) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.wifi_off_rounded, color: palette.accent, size: 44),
            const SizedBox(height: 12),
            Text(
              errorMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 17,
                color: palette.ink,
              ),
            ),
            if (onRetry != null) ...<Widget>[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ],
        ),
      );
    }
    if (page == null || !fontReady) {
      return Center(child: CircularProgressIndicator(color: palette.frame));
    }
    return LayoutBuilder(
      builder: (context, constraints) => _PageLines(
        page: page,
        size: constraints.biggest,
        palette: palette,
        fontFamily: MushafFontService.familyFor(page.pageNumber),
        selectedVerseKey: selectedVerseKey,
        bookmarkedVerseKey: bookmarkedVerseKey,
        onVerseTap: onVerseTap,
      ),
    );
  }
}

class _PageLines extends StatelessWidget {
  const _PageLines({
    required this.page,
    required this.size,
    required this.palette,
    required this.fontFamily,
    required this.selectedVerseKey,
    required this.bookmarkedVerseKey,
    required this.onVerseTap,
  });

  final MushafPageData page;
  final Size size;
  final MushafPalette palette;
  final String fontFamily;
  final String? selectedVerseKey;
  final String? bookmarkedVerseKey;
  final ValueChanged<String> onVerseTap;

  static const double _probeSize = 100;

  double _measure(String text, double fontSize) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontFamily: fontFamily, fontSize: fontSize, height: 1),
      ),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final opening = page.isOpeningPage;
    final width = opening ? size.width * 0.78 : size.width;
    final slotsHeight = opening ? size.height * 0.62 : size.height;
    final lineHeight = slotsHeight / page.lines.length;

    // حجم الخط: أطول سطر يملأ العرض، دون تجاوز ارتفاع السطر.
    final probeWidths = <int, List<double>>{};
    var widest = 1.0;
    for (final line in page.lines) {
      if (line.type != MushafLineType.text) {
        continue;
      }
      final widths = <double>[
        for (final word in line.words) _measure(word.code, _probeSize),
      ];
      probeWidths[line.number] = widths;
      final total = widths.fold<double>(0, (a, b) => a + b);
      if (total > widest) {
        widest = total;
      }
    }
    final widthBased = _probeSize * width * (opening ? 0.94 : 0.985) / widest;
    final fontSize = widthBased.clamp(8.0, lineHeight * 0.78).toDouble();
    final scale = fontSize / _probeSize;

    final lines = <Widget>[
      for (final line in page.lines)
        SizedBox(
          height: lineHeight,
          child: switch (line.type) {
            MushafLineType.surahHeader => Center(
              child: SurahHeaderBox(
                chapterId: line.chapterId ?? 1,
                height: lineHeight * 0.95,
                palette: palette,
              ),
            ),
            MushafLineType.bismillah => Center(
              child: Text(
                SurahGlyphs.bismillah,
                textDirection: TextDirection.rtl,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: TextStyle(
                  fontFamily: SurahGlyphs.fontFamily,
                  fontWeight: FontWeight.normal,
                  decoration: TextDecoration.none,
                  fontSize: (size.width / 14.5).clamp(10.0, lineHeight * 0.62),
                  height: 1,
                  color: palette.ink,
                ),
              ),
            ),
            MushafLineType.empty => const SizedBox.shrink(),
            MushafLineType.text => _buildTextLine(
              line,
              (probeWidths[line.number] ?? const <double>[])
                  .map((w) => w * scale)
                  .toList(),
              width,
              fontSize,
              lineHeight,
              justify: !opening,
            ),
          },
        ),
    ];

    final column = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: lines,
    );
    if (!opening) {
      return column;
    }
    return Center(
      child: SizedBox(width: width, child: column),
    );
  }

  Widget _buildTextLine(
    MushafLine line,
    List<double> widths,
    double width,
    double fontSize,
    double lineHeight, {
    required bool justify,
  }) {
    final natural = widths.fold<double>(0, (a, b) => a + b);
    final count = line.words.length;
    final fillsLine = justify && natural >= width * 0.82 && count > 1;
    final gap = fillsLine
        ? ((width - natural) / (count - 1)).clamp(0.0, fontSize).toDouble()
        : fontSize * 0.12;

    final children = <Widget>[];
    for (var i = 0; i < count; i++) {
      final word = line.words[i];
      final selected = word.verseKey == selectedVerseKey;
      final bookmarked = word.verseKey == bookmarkedVerseKey;
      children.add(
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onVerseTap(word.verseKey),
          child: Container(
            height: lineHeight,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? palette.highlight
                  : bookmarked
                  ? palette.accent.withValues(alpha: 0.16)
                  : null,
            ),
            child: Text(
              word.code,
              textDirection: TextDirection.rtl,
              softWrap: false,
              style: TextStyle(
                fontFamily: fontFamily,
                fontWeight: FontWeight.normal,
                decoration: TextDecoration.none,
                fontSize: fontSize,
                height: 1,
                color: palette.ink,
              ),
            ),
          ),
        ),
      );
      if (i < count - 1) {
        children.add(SizedBox(width: gap));
      }
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        textDirection: TextDirection.rtl,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _PageNumber extends StatelessWidget {
  const _PageNumber({required this.pageNumber, required this.palette});

  final int pageNumber;
  final MushafPalette palette;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Center(
        child: Text(
          ArabicUtils.toArabicDigits(pageNumber),
          style: TextStyle(
            fontFamily: 'Amiri',
            fontSize: 16,
            height: 1,
            fontWeight: FontWeight.w700,
            color: palette.ink.withValues(alpha: 0.85),
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}
