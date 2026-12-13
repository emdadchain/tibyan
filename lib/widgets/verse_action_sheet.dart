import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_scope.dart';
import '../core/arabic_utils.dart';
import '../core/theme.dart';
import '../models/quran_models.dart';
import '../services/api_service.dart';

/// يفتح النافذة السفلية الخاصة بالآية: التفسير الميسر، حفظ الفاصل، النسخ والمشاركة.
Future<void> showVerseActionSheet({
  required BuildContext context,
  required Chapter chapter,
  required Verse verse,
  int? pageNumber,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => VerseActionSheet(
      chapter: chapter,
      verse: verse,
      pageNumber: pageNumber,
    ),
  );
}

class VerseActionSheet extends StatefulWidget {
  const VerseActionSheet({
    super.key,
    required this.chapter,
    required this.verse,
    this.pageNumber,
  });

  final Chapter chapter;
  final Verse verse;
  final int? pageNumber;

  @override
  State<VerseActionSheet> createState() => _VerseActionSheetState();
}

class _VerseActionSheetState extends State<VerseActionSheet> {
  late Future<Tafsir> _tafsirFuture;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _tafsirFuture = AppScope.of(context).api.getTafsir(widget.verse.verseKey);
  }

  void _retryTafsir() {
    setState(() {
      _tafsirFuture = AppScope.of(context).api.getTafsir(widget.verse.verseKey);
    });
  }

  /// نص الآية منسقاً مع اسم السورة ورقم الآية.
  String get _formattedVerse {
    final verseNumber = ArabicUtils.toArabicDigits(widget.verse.verseNumber);
    return '﴿${widget.verse.textUthmani}﴾\n'
        '[سورة ${widget.chapter.nameArabic}: الآية $verseNumber]\n'
        '— تطبيق تِبيان';
  }

  Future<void> _saveBookmark() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await AppScope.of(context).settings.saveBookmark(
      chapterId: widget.chapter.id,
      chapterName: widget.chapter.nameArabic,
      verseNumber: widget.verse.verseNumber,
      pageNumber: widget.pageNumber,
    );
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'تم حفظ الفاصل عند سورة ${widget.chapter.nameArabic}، '
            'الآية ${ArabicUtils.toArabicDigits(widget.verse.verseNumber)}',
          ),
        ),
      );
  }

  Future<void> _copyVerse() async {
    await Clipboard.setData(ClipboardData(text: _formattedVerse));
    await HapticFeedback.lightImpact();
    if (!mounted) {
      return;
    }
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() => _copied = false);
    }
  }

  Future<void> _shareVerse(BuildContext buttonContext) async {
    final box = buttonContext.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    await SharePlus.instance.share(
      ShareParams(
        text: _formattedVerse,
        subject: 'سورة ${widget.chapter.nameArabic}',
        sharePositionOrigin: origin,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = AppScope.settingsOf(context);
    final bookmark = settings.bookmark;
    final isBookmarked =
        bookmark != null &&
        bookmark.chapterId == widget.chapter.id &&
        bookmark.verseNumber == widget.verse.verseNumber;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.35,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'سورة ${widget.chapter.nameArabic} • '
                    'الآية ${ArabicUtils.toArabicDigits(widget.verse.verseNumber)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isBookmarked)
                  const Icon(Icons.bookmark_rounded, color: AppColors.gold),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer.withValues(
                  alpha: 0.35,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.6),
                ),
              ),
              child: Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(
                      text: '${widget.verse.textUthmani} ',
                      style: AppTheme.quranTextStyle(
                        fontSize: 22,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    TextSpan(
                      text: ArabicUtils.verseMarker(widget.verse.verseNumber),
                      style: AppTheme.verseNumberStyle(fontSize: 22),
                    ),
                  ],
                ),
                textAlign: TextAlign.justify,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _saveBookmark,
                    icon: Icon(
                      isBookmarked
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_add_outlined,
                    ),
                    label: const Text('حفظ كفاصل قراءة'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _copyVerse,
                    icon: Icon(
                      _copied ? Icons.check_rounded : Icons.copy_rounded,
                    ),
                    label: Text(_copied ? 'تم النسخ' : 'نسخ الآية'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Builder(
                    builder: (buttonContext) => OutlinedButton.icon(
                      onPressed: () => _shareVerse(buttonContext),
                      icon: const Icon(Icons.share_rounded),
                      label: const Text('مشاركة الآية'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              children: <Widget>[
                const Icon(Icons.menu_book_rounded, color: AppColors.gold),
                const SizedBox(width: 8),
                Text(
                  'التفسير الميسر',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            FutureBuilder<Tafsir>(
              future: _tafsirFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  final message = error is ApiException
                      ? error.message
                      : 'تعذر تحميل التفسير.';
                  return Column(
                    children: <Widget>[
                      const SizedBox(height: 8),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _retryTafsir,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('إعادة المحاولة'),
                      ),
                    ],
                  );
                }
                final tafsir = snapshot.requireData;
                return SelectableText(
                  tafsir.text,
                  textAlign: TextAlign.justify,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 18,
                    height: 1.9,
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
