import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/arabic_utils.dart';
import '../../services/tools_store.dart';
import 'tools_widgets.dart';

/// متابعة الختمة: إنشاء ختمة بمدة محددة، وعرض الأوراد والتقدّم.
class KhatmaScreen extends StatelessWidget {
  const KhatmaScreen({super.key});

  static const List<int> _durations = <int>[7, 10, 15, 20, 30, 60];

  Future<void> _confirmCancel(BuildContext context, ToolsStore store) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إنهاء الختمة'),
        content: const Text('سيُحذف تقدّمك في هذه الختمة. هل تريد المتابعة؟'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('تراجع'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('إنهاء'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await store.cancelKhatma();
    }
  }

  Future<void> _editProgress(BuildContext context, ToolsStore store) async {
    final controller = TextEditingController(
      text: '${store.khatma?.progressPage ?? 0}',
    );
    final value = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('آخر صفحة أتممتها'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          decoration: const InputDecoration(hintText: 'من ٠ إلى ٦٠٤'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
              context,
              int.tryParse(ArabicUtils.toWesternDigits(controller.text)),
            ),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null) {
      await store.setKhatmaProgress(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).tools;
    return Scaffold(
      appBar: AppBar(title: const Text('الختمة')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final plan = store.khatma;
          if (plan == null) {
            return _NewKhatma(
              durations: _durations,
              onStart: store.startKhatma,
            );
          }
          return _KhatmaProgress(
            plan: plan,
            onContinue: () => openMushafAtPage(context, plan.resumePage),
            onMarkWird: () =>
                store.setKhatmaProgress(plan.wirdRange(plan.currentWird).$2),
            onEdit: () => _editProgress(context, store),
            onCancel: () => _confirmCancel(context, store),
          );
        },
      ),
    );
  }
}

class _NewKhatma extends StatelessWidget {
  const _NewKhatma({required this.durations, required this.onStart});

  final List<int> durations;
  final Future<void> Function(int days) onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        Icon(
          Icons.auto_stories_outlined,
          size: 56,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 12),
        Text(
          'في كم يوماً تريد ختم القرآن؟',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(
          'نقسّم صفحات المصحف الـ٦٠٤ على الأيام، ونحسب تقدّمك تلقائياً '
          'كلما قلّبت الصفحات بالترتيب.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        for (final days in durations)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ToolCard(
              onTap: () => onStart(days),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${ArabicUtils.toArabicDigits(days)} '
                      '${days <= 10 ? 'أيام' : 'يوماً'}',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    'نحو ${ArabicUtils.toArabicDigits((604 / days).ceil())} '
                    'صفحة يومياً',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_left),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _KhatmaProgress extends StatelessWidget {
  const _KhatmaProgress({
    required this.plan,
    required this.onContinue,
    required this.onMarkWird,
    required this.onEdit,
    required this.onCancel,
  });

  final KhatmaPlan plan;
  final VoidCallback onContinue;
  final VoidCallback onMarkWird;
  final VoidCallback onEdit;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();
    final behind = plan.daysBehind(now);
    final (first, last) = plan.wirdRange(plan.currentWird);
    final day = plan.dayNumber(now).clamp(1, plan.days);

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: <Widget>[
        ToolCard(
          child: Column(
            children: <Widget>[
              SizedBox(
                width: 140,
                height: 140,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    CircularProgressIndicator(
                      value: plan.overallProgress,
                      strokeWidth: 10,
                      color: scheme.primary,
                      backgroundColor: theme.dividerColor,
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            '${ArabicUtils.toArabicDigits((plan.overallProgress * 100).round())}٪',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text('من الختمة', style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                plan.isComplete
                    ? 'أتممت الختمة، تقبّل الله منك'
                    : 'اليوم ${ArabicUtils.toArabicDigits(day)} من '
                          '${ArabicUtils.toArabicDigits(plan.days)}',
                style: theme.textTheme.titleMedium,
              ),
              if (behind > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    KhatmaPlan.behindMessage(behind),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (!plan.isComplete)
          ToolCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'الورد ${ArabicUtils.toArabicDigits(plan.currentWird)}: '
                  'من صفحة ${ArabicUtils.toArabicDigits(first)} '
                  'إلى ${ArabicUtils.toArabicDigits(last)}',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: plan.currentWirdProgress,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(8),
                  color: scheme.primary,
                  backgroundColor: theme.dividerColor,
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: onContinue,
                  icon: const Icon(Icons.menu_book),
                  label: Text(
                    'تابع من صفحة ${ArabicUtils.toArabicDigits(plan.resumePage)}',
                  ),
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: onMarkWird,
                  icon: const Icon(Icons.check),
                  label: const Text('أتممت ورد اليوم'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        ToolCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('تعديل آخر صفحة قرأتها'),
                subtitle: Text(
                  'الآن: صفحة ${ArabicUtils.toArabicDigits(plan.progressPage)}',
                ),
                onTap: onEdit,
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.restart_alt, color: scheme.error),
                title: Text(
                  plan.isComplete ? 'ابدأ ختمة جديدة' : 'إنهاء الختمة',
                  style: TextStyle(color: scheme.error),
                ),
                onTap: onCancel,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
