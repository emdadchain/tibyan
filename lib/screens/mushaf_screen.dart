import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:turnable_page/turnable_page.dart';

import '../core/app_scope.dart';
import '../core/arabic_utils.dart';
import '../models/mushaf_models.dart';
import '../models/quran_models.dart';
import '../services/api_service.dart';
import '../widgets/audio_player_bar.dart';
import '../widgets/mushaf/mushaf_ornaments.dart';
import '../widgets/mushaf/mushaf_page_view.dart';
import '../widgets/verse_action_sheet.dart';

/// شاشة المصحف: 604 صفحة بخط مجمع الملك فهد مع تقليب واقعي للصفحات وصوت.
class MushafScreen extends StatefulWidget {
  const MushafScreen({
    super.key,
    required this.chapters,
    required this.initialPage,
    this.highlightVerseKey,
  });

  final List<Chapter> chapters;
  final int initialPage;

  /// آية تُميَّز عند الفتح (من فاصل القراءة).
  final String? highlightVerseKey;

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  final PageFlipController _controller = PageFlipController();
  final AudioPlayer _flipPlayer = AudioPlayer(playerId: 'tibyan_page_flip');
  final Map<int, MushafPageData> _pages = <int, MushafPageData>{};
  final Map<int, String> _errors = <int, String>{};
  final Set<int> _loading = <int>{};

  late int _currentPage;
  String? _selectedVerseKey;
  bool _showChrome = true;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(1, MushafPageData.totalPages);
    _selectedVerseKey = widget.highlightVerseKey;
    unawaited(_flipPlayer.setReleaseMode(ReleaseMode.stop));
    unawaited(_flipPlayer.setPlayerMode(PlayerMode.lowLatency));
    unawaited(_flipPlayer.setSource(AssetSource('sounds/page_flip.wav')));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prepareAround(_currentPage);
      if (widget.highlightVerseKey != null) {
        Future<void>.delayed(const Duration(seconds: 3), () {
          if (mounted && _selectedVerseKey == widget.highlightVerseKey) {
            setState(() => _selectedVerseKey = null);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _flipPlayer.dispose();
    super.dispose();
  }

  /// يجهّز الصفحة الحالية ثم صفحتين قبلها وبعدها.
  void _prepareAround(int page) {
    unawaited(_preparePage(page));
    for (final offset in const <int>[1, -1, 2, -2]) {
      final other = page + offset;
      if (other >= 1 && other <= MushafPageData.totalPages) {
        unawaited(_preparePage(other));
      }
    }
  }

  Future<void> _preparePage(int page) async {
    final scope = AppScope.of(context);
    if (_loading.contains(page) ||
        (_pages.containsKey(page) && scope.fonts.isLoaded(page))) {
      return;
    }
    _loading.add(page);
    if (_errors.remove(page) != null && mounted) {
      setState(() {});
    }
    try {
      final results = await Future.wait<Object?>(<Future<Object?>>[
        scope.api.getMushafPage(page),
        scope.fonts.ensurePageFont(page).then((_) => null),
      ]);
      if (!mounted) {
        return;
      }
      setState(() => _pages[page] = results.first! as MushafPageData);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _errors[page] = error.message);
      }
    } on Exception {
      if (mounted) {
        setState(() => _errors[page] = 'تعذر تحميل الصفحة.');
      }
    } finally {
      _loading.remove(page);
    }
  }

  Chapter? _chapterById(int id) {
    for (final chapter in widget.chapters) {
      if (chapter.id == id) {
        return chapter;
      }
    }
    return null;
  }

  /// السورة الظاهرة في الصفحة (آخر سورة بدأت قبلها أو فيها).
  Chapter? _chapterForPage(int page) {
    final data = _pages[page];
    if (data != null && data.chapterIds.isNotEmpty) {
      return _chapterById(data.chapterIds.first);
    }
    Chapter? result;
    for (final chapter in widget.chapters) {
      final start = chapter.startPage;
      if (start != null && start <= page) {
        result = chapter;
      }
    }
    return result;
  }

  void _onPageTurn(FlipDirection direction) {
    unawaited(_playFlipSound());
  }

  Future<void> _playFlipSound() async {
    try {
      await _flipPlayer.stop();
      await _flipPlayer.resume();
    } on Exception {
      // الصوت تحسين اختياري؛ لا نوقف التقليب إن فشل.
    }
  }

  void _onPageChanged(int leftIndex, int? rightIndex) {
    final page = leftIndex + 1;
    if (page == _currentPage) {
      return;
    }
    setState(() {
      _currentPage = page;
      _selectedVerseKey = null;
    });
    AppScope.of(context).tools.recordPageOpened(page);
    _prepareAround(page);
  }

  Future<void> _onVerseTap(String verseKey) async {
    final api = AppScope.of(context).api;
    final chapterId = int.parse(verseKey.split(':').first);
    final verseNumber = int.parse(verseKey.split(':').last);
    final chapter = _chapterById(chapterId);
    if (chapter == null) {
      return;
    }
    setState(() => _selectedVerseKey = verseKey);
    try {
      final verses = await api.getVerses(chapterId);
      final verse = verses.firstWhere(
        (item) => item.verseNumber == verseNumber,
        orElse: () => verses.first,
      );
      if (!mounted) {
        return;
      }
      await showVerseActionSheet(
        context: context,
        chapter: chapter,
        verse: verse,
        pageNumber: _currentPage,
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) {
        setState(() => _selectedVerseKey = null);
      }
    }
  }

  Future<void> _openSurahPicker() async {
    final chapter = await showModalBottomSheet<Chapter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        builder: (context, scrollController) => ListView.builder(
          controller: scrollController,
          itemCount: widget.chapters.length,
          itemBuilder: (context, index) {
            final item = widget.chapters[index];
            return ListTile(
              leading: Text(
                ArabicUtils.toArabicDigits(item.id),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              title: Text('سورة ${item.nameArabic}'),
              trailing: item.startPage == null
                  ? null
                  : Text('ص ${ArabicUtils.toArabicDigits(item.startPage!)}'),
              onTap: () => Navigator.of(context).pop(item),
            );
          },
        ),
      ),
    );
    final page = chapter?.startPage;
    if (page != null && mounted) {
      _controller.jumpToPage(page - 1);
      _onPageChanged(page - 1, null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.settingsOf(context);
    final palette = MushafPalette.of(context);
    final chapter = _chapterForPage(_currentPage);
    final bookmark = settings.bookmark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: settings.isDarkMode
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: palette.paper,
        body: Stack(
          children: <Widget>[
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) => TurnablePage(
                  controller: _controller,
                  pageCount: MushafPageData.totalPages,
                  pageViewMode: PageViewMode.single,
                  textDirection: TextDirection.rtl,
                  aspectRatio: constraints.maxWidth / constraints.maxHeight,
                  pageCacheExtent: 2,
                  semanticsValueBuilder: (index, count) =>
                      'صفحة ${index + 1} من $count',
                  settings: FlipSettings(
                    startPageIndex: _currentPage - 1,
                    flipOnTap: false,
                    hapticFeedback: true,
                    flippingTime: 650,
                    pageBackgroundColor: palette.paper,
                    maxShadowOpacity: 0.55,
                  ),
                  onPageTurn: _onPageTurn,
                  onPageChanged: _onPageChanged,
                  builder: (context, index, constraints) {
                    final page = index + 1;
                    final pageChapter = _chapterForPage(page);
                    return GestureDetector(
                      onDoubleTap: () =>
                          setState(() => _showChrome = !_showChrome),
                      child: MushafPageView(
                        pageNumber: page,
                        data: _pages[page],
                        fontReady: AppScope.of(context).fonts.isLoaded(page),
                        surahName: pageChapter == null
                            ? ''
                            : 'سورة ${pageChapter.nameArabic}',
                        selectedVerseKey: _selectedVerseKey,
                        bookmarkedVerseKey: bookmark?.verseKey,
                        errorMessage: _errors[page],
                        onRetry: () => _preparePage(page),
                        onVerseTap: _onVerseTap,
                      ),
                    );
                  },
                ),
              ),
            ),
            if (_showChrome)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        _RoundButton(
                          icon: Icons.arrow_forward_rounded,
                          tooltip: 'رجوع',
                          onPressed: () => Navigator.of(context).maybePop(),
                          palette: palette,
                        ),
                        const SizedBox(width: 6),
                        _RoundButton(
                          icon: Icons.format_list_bulleted_rounded,
                          tooltip: 'الانتقال إلى سورة',
                          onPressed: _openSurahPicker,
                          palette: palette,
                        ),
                        const SizedBox(width: 6),
                        _RoundButton(
                          icon: settings.isDarkMode
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                          tooltip: settings.isDarkMode
                              ? 'الوضع النهاري'
                              : 'الوضع الليلي',
                          onPressed: settings.toggleDarkMode,
                          palette: palette,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        bottomNavigationBar: _showChrome && chapter != null
            ? AudioPlayerBar(key: ValueKey<int>(chapter.id), chapter: chapter)
            : null,
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.palette,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final MushafPalette palette;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: palette.headerFill.withValues(alpha: 0.92),
        shape: CircleBorder(side: BorderSide(color: palette.accent)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 28,
            child: Icon(icon, size: 16, color: palette.frame),
          ),
        ),
      ),
    );
  }
}
