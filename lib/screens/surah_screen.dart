import 'package:material_ui/material_ui.dart';

import '../core/app_scope.dart';
import '../core/arabic_utils.dart';
import '../core/theme.dart';
import '../models/quran_models.dart';
import '../services/api_service.dart';
import '../widgets/audio_player_bar.dart';
import '../widgets/verse_action_sheet.dart';

/// شاشة المصحف: آيات السورة بالرسم العثماني مع البسملة، التحكم بحجم الخط،
/// الوضع الليلي، نافذة التفسير، والمشغل الصوتي.
class SurahScreen extends StatefulWidget {
  const SurahScreen({super.key, required this.chapter, this.initialVerse});

  final Chapter chapter;

  /// رقم الآية التي يُمرَّر إليها تلقائياً (من فاصل القراءة).
  final int? initialVerse;

  @override
  State<SurahScreen> createState() => _SurahScreenState();
}

class _SurahScreenState extends State<SurahScreen> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _verseKeys = <int, GlobalKey>{};

  List<Verse> _verses = <Verse>[];
  bool _isLoading = true;
  String? _errorMessage;
  int? _highlightedVerse;

  @override
  void initState() {
    super.initState();
    _highlightedVerse = widget.initialVerse;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadVerses());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadVerses({bool forceRefresh = false}) async {
    final api = AppScope.of(context).api;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final verses = await api.getVerses(
        widget.chapter.id,
        forceRefresh: forceRefresh,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _verses = verses;
        _isLoading = false;
        _verseKeys
          ..clear()
          ..addEntries(
            verses.map(
              (verse) => MapEntry<int, GlobalKey>(
                verse.verseNumber,
                GlobalKey(debugLabel: 'verse_${verse.verseKey}'),
              ),
            ),
          );
      });
      _scrollToInitialVerse();
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = error.message;
      });
    }
  }

  void _scrollToInitialVerse() {
    final target = widget.initialVerse;
    if (target == null || target <= 1) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final targetContext = _verseKeys[target]?.currentContext;
      if (targetContext == null || !targetContext.mounted) {
        return;
      }
      await Scrollable.ensureVisible(
        targetContext,
        alignment: 0.15,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
      await Future<void>.delayed(const Duration(seconds: 3));
      if (mounted) {
        setState(() => _highlightedVerse = null);
      }
    });
  }

  Future<void> _openVerse(Verse verse) async {
    setState(() => _highlightedVerse = verse.verseNumber);
    await showVerseActionSheet(
      context: context,
      chapter: widget.chapter,
      verse: verse,
    );
    if (mounted) {
      setState(() => _highlightedVerse = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.settingsOf(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('سورة ${widget.chapter.nameArabic}'),
        actions: <Widget>[
          IconButton(
            tooltip: 'تصغير الخط',
            onPressed:
                settings.canDecreaseFont ? settings.decreaseFontSize : null,
            icon: const Icon(Icons.text_decrease_rounded),
          ),
          Center(
            child: Text(
              ArabicUtils.toArabicDigits(settings.fontSize.round()),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            onPressed:
                settings.canIncreaseFont ? settings.increaseFontSize : null,
            icon: const Icon(Icons.text_increase_rounded),
          ),
          IconButton(
            tooltip: settings.isDarkMode ? 'الوضع النهاري' : 'الوضع الليلي',
            onPressed: settings.toggleDarkMode,
            icon: Icon(
              settings.isDarkMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: _buildBody(settings.fontSize),
      bottomNavigationBar: AudioPlayerBar(chapter: widget.chapter),
    );
  }

  Widget _buildBody(double fontSize) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _verses.isEmpty) {
      final theme = Theme.of(context);
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.wifi_off_rounded,
                size: 56,
                color: theme.colorScheme.secondary,
              ),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => _loadVerses(forceRefresh: true),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }

    return Scrollbar(
      controller: _scrollController,
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _SurahHeader(chapter: widget.chapter),
            if (widget.chapter.showsBismillah)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  ArabicUtils.bismillah,
                  textAlign: TextAlign.center,
                  style: AppTheme.bismillahStyle(
                    fontSize: fontSize,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            const SizedBox(height: 4),
            for (final verse in _verses)
              _VerseItem(
                key: _verseKeys[verse.verseNumber],
                verse: verse,
                fontSize: fontSize,
                isHighlighted: verse.verseNumber == _highlightedVerse,
                isBookmarked: _isBookmarked(verse),
                onTap: () => _openVerse(verse),
              ),
          ],
        ),
      ),
    );
  }

  bool _isBookmarked(Verse verse) {
    final bookmark = AppScope.settingsOf(context).bookmark;
    return bookmark != null &&
        bookmark.chapterId == widget.chapter.id &&
        bookmark.verseNumber == verse.verseNumber;
  }
}

class _SurahHeader extends StatelessWidget {
  const _SurahHeader({required this.chapter});

  final Chapter chapter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: isLight ? AppColors.emerald : AppColors.darkCard,
        border: Border.all(color: AppColors.gold, width: 1.4),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(child: _GoldOrnamentLine()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'سورة ${chapter.nameArabic}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Expanded(child: _GoldOrnamentLine()),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${chapter.revelationLabel} • '
            'آياتها ${ArabicUtils.toArabicDigits(chapter.versesCount)} • '
            'ترتيبها ${ArabicUtils.toArabicDigits(chapter.id)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.goldSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoldOrnamentLine extends StatelessWidget {
  const _GoldOrnamentLine();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Container(
            height: 1.2,
            color: AppColors.gold.withValues(alpha: 0.8),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Icon(Icons.star_rounded, size: 12, color: AppColors.gold),
        ),
        Expanded(
          child: Container(
            height: 1.2,
            color: AppColors.gold.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }
}

class _VerseItem extends StatelessWidget {
  const _VerseItem({
    super.key,
    required this.verse,
    required this.fontSize,
    required this.isHighlighted,
    required this.isBookmarked,
    required this.onTap,
  });

  final Verse verse;
  final double fontSize;
  final bool isHighlighted;
  final bool isBookmarked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlightColor = theme.colorScheme.secondaryContainer.withValues(
      alpha: theme.brightness == Brightness.light ? 0.6 : 0.35,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: isHighlighted ? highlightColor : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: BorderDirectional(
                start: BorderSide(
                  color: isBookmarked ? AppColors.gold : Colors.transparent,
                  width: 3,
                ),
              ),
            ),
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(
                    text: '${verse.textUthmani} ',
                    style: AppTheme.quranTextStyle(
                      fontSize: fontSize,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  TextSpan(
                    text: ArabicUtils.verseMarker(verse.verseNumber),
                    style: AppTheme.verseNumberStyle(fontSize: fontSize),
                  ),
                  if (isBookmarked)
                    const WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(start: 6),
                        child: Icon(
                          Icons.bookmark_rounded,
                          size: 18,
                          color: AppColors.gold,
                        ),
                      ),
                    ),
                ],
              ),
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
            ),
          ),
        ),
      ),
    );
  }
}
