import 'package:material_ui/material_ui.dart';

import '../core/app_scope.dart';
import '../core/arabic_utils.dart';
import '../core/theme.dart';
import '../models/quran_models.dart';
import '../services/api_service.dart';
import '../widgets/surah_number_frame.dart';
import 'mushaf_screen.dart';

/// الشاشة الرئيسية: فهرس السور، البحث الفوري، وبطاقة متابعة القراءة.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<Chapter> _chapters = <Chapter>[];
  String _query = '';
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadChapters());
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final value = _searchController.text;
    if (value != _query) {
      setState(() => _query = value);
    }
  }

  Future<void> _loadChapters({bool forceRefresh = false}) async {
    final api = AppScope.of(context).api;
    setState(() {
      _isLoading = _chapters.isEmpty;
      _errorMessage = null;
    });
    try {
      final chapters = await api.getChapters(forceRefresh: forceRefresh);
      if (!mounted) {
        return;
      }
      setState(() {
        _chapters = chapters;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = error.message;
      });
      if (_chapters.isNotEmpty) {
        _showSnackBar(error.message);
      }
    }
  }

  List<Chapter> get _filteredChapters {
    final normalizedQuery = ArabicUtils.normalizeForSearch(_query);
    if (normalizedQuery.isEmpty) {
      return _chapters;
    }

    final number = int.tryParse(normalizedQuery);
    if (number != null) {
      return _chapters
          .where((chapter) => chapter.id.toString().startsWith('$number'))
          .toList();
    }

    return _chapters.where((chapter) {
      final arabic = ArabicUtils.normalizeForSearch(chapter.nameArabic);
      final latin = chapter.nameSimple.toLowerCase();
      return arabic.contains(normalizedQuery) ||
          latin.contains(normalizedQuery);
    }).toList();
  }

  Future<void> _openChapter(
    Chapter chapter, {
    int? page,
    String? highlightVerseKey,
  }) async {
    var targetPage = page ?? chapter.startPage;
    if (targetPage == null) {
      try {
        targetPage = await AppScope.of(context).api
            .getVersePage('${chapter.id}:1');
      } on ApiException catch (error) {
        _showSnackBar(error.message);
        return;
      }
    }
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MushafScreen(
          chapters: _chapters,
          initialPage: targetPage!,
          highlightVerseKey: highlightVerseKey,
        ),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openBookmark(ReadingBookmark bookmark) async {
    Chapter? chapter;
    for (final item in _chapters) {
      if (item.id == bookmark.chapterId) {
        chapter = item;
        break;
      }
    }
    if (chapter == null) {
      _showSnackBar('جارٍ تحميل الفهرس، حاول بعد لحظات.');
      return;
    }
    var page = bookmark.pageNumber;
    if (page == null) {
      try {
        page = await AppScope.of(context).api.getVersePage(bookmark.verseKey);
      } on ApiException catch (error) {
        _showSnackBar(error.message);
        return;
      }
    }
    await _openChapter(
      chapter,
      page: page,
      highlightVerseKey: bookmark.verseKey,
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.settingsOf(context);
    final bookmark = settings.bookmark;
    final filtered = _filteredChapters;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تِبيان'),
        actions: <Widget>[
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
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: Theme.of(context).colorScheme.primary,
          onRefresh: () => _loadChapters(forceRefresh: true),
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              if (bookmark != null && _query.isEmpty)
                SliverToBoxAdapter(
                  child: _ContinueReadingCard(
                    bookmark: bookmark,
                    onTap: () => _openBookmark(bookmark),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    style: Theme.of(context).textTheme.titleMedium,
                    decoration: InputDecoration(
                      hintText: 'ابحث باسم السورة أو رقمها',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'مسح البحث',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: _searchController.clear,
                            ),
                    ),
                  ),
                ),
              ),
              ..._buildContent(filtered),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildContent(List<Chapter> filtered) {
    if (_isLoading) {
      return const <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    if (_chapters.isEmpty) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: _MessageView(
            icon: Icons.wifi_off_rounded,
            message: _errorMessage ?? 'تعذر تحميل فهرس السور.',
            actionLabel: 'إعادة المحاولة',
            onAction: () => _loadChapters(forceRefresh: true),
          ),
        ),
      ];
    }

    if (filtered.isEmpty) {
      return const <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: _MessageView(
            icon: Icons.search_off_rounded,
            message: 'لا توجد سورة مطابقة لبحثك.',
          ),
        ),
      ];
    }

    final api = AppScope.of(context).api;
    return <Widget>[
      SliverList.builder(
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          final chapter = filtered[index];
          return _ChapterTile(
            chapter: chapter,
            isAvailableOffline: api.isChapterCached(chapter.id),
            onTap: () => _openChapter(chapter),
          );
        },
      ),
    ];
  }
}

class _ContinueReadingCard extends StatelessWidget {
  const _ContinueReadingCard({required this.bookmark, required this.onTap});

  final ReadingBookmark bookmark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Material(
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: <Color>[AppColors.navy, Color(0xFF243A6E)],
            ),
            border: Border.all(color: AppColors.gold, width: 1.2),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.12),
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: const Icon(
                      Icons.bookmark_rounded,
                      color: AppColors.gold,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'متابعة القراءة',
                          style: textTheme.labelLarge?.copyWith(
                            color: AppColors.goldSoft,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'سورة ${bookmark.chapterName}',
                          style: textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'الآية ${ArabicUtils.toArabicDigits(bookmark.verseNumber)}',
                          style: textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppColors.gold,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({
    required this.chapter,
    required this.isAvailableOffline,
    required this.onTap,
  });

  final Chapter chapter;
  final bool isAvailableOffline;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: <Widget>[
              SurahNumberFrame(number: chapter.id),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'سورة ${chapter.nameArabic}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${chapter.revelationLabel} • '
                      '${ArabicUtils.toArabicDigits(chapter.versesCount)} '
                      '${_versesWord(chapter.versesCount)}',
                      style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
              if (isAvailableOffline)
                Tooltip(
                  message: 'متاحة بدون إنترنت',
                  child: Icon(
                    Icons.offline_pin_rounded,
                    size: 20,
                    color: theme.colorScheme.secondary,
                  ),
                ),
              const SizedBox(width: 6),
              Icon(
                chapter.isMakki
                    ? Icons.location_city_rounded
                    : Icons.mosque_rounded,
                size: 20,
                color: muted,
                semanticLabel: chapter.revelationLabel,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// صيغة التمييز العددي: ٣ آيات، ١١ آية، ١٠٣ آيات.
  static String _versesWord(int count) {
    final lastTwo = count % 100;
    if (lastTwo >= 3 && lastTwo <= 10) {
      return 'آيات';
    }
    return 'آية';
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(icon, size: 56, color: theme.colorScheme.secondary),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
