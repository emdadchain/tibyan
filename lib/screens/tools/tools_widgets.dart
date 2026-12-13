import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../mushaf_screen.dart';

/// عنوان قسم في صفحة الأدوات مع رابط «المزيد» اختياري.
class ToolSectionHeader extends StatelessWidget {
  const ToolSectionHeader({super.key, required this.title, this.onMore});

  final String title;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 12, 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (onMore != null)
            TextButton(
              onPressed: onMore,
              style: TextButton.styleFrom(
                foregroundColor: scheme.secondary,
                visualDensity: VisualDensity.compact,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('المزيد'),
                  SizedBox(width: 2),
                  Icon(Icons.chevron_left, size: 18),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// بطاقة بيضاء بحواف مستديرة تحتوي أداة.
class ToolCard extends StatelessWidget {
  const ToolCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: theme.cardColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.6)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// يفتح المصحف على صفحة معيّنة بعد تحميل فهرس السور (من الذاكرة المحلية).
Future<void> openMushafAtPage(BuildContext context, int page) async {
  final api = AppScope.of(context).api;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  try {
    final chapters = await api.getChapters();
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => MushafScreen(chapters: chapters, initialPage: page),
      ),
    );
  } on Exception {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('تعذّر فتح المصحف. تحقق من الاتصال وأعد المحاولة.'),
        ),
      );
  }
}
