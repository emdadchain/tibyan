import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/arabic_utils.dart';
import '../../services/notification_service.dart';
import '../../services/prayer_service.dart';
import '../../services/tools_store.dart';
import 'tools_widgets.dart';

/// إعدادات تنبيهات مواقيت الصلاة: التفعيل، واختيار الصلوات، وتنبيه تجريبي.
class PrayerAlertsScreen extends StatefulWidget {
  const PrayerAlertsScreen({super.key});

  @override
  State<PrayerAlertsScreen> createState() => _PrayerAlertsScreenState();
}

class _PrayerAlertsScreenState extends State<PrayerAlertsScreen> {
  AlertPermissionStatus? _permission;
  bool _busy = false;

  NotificationService get _service => NotificationService.instance;

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggle(ToolsStore store, bool enabled) async {
    if (!enabled) {
      await store.setPrayerAlertsEnabled(false);
      _snack('أُوقفت تنبيهات الصلاة.');
      return;
    }
    setState(() => _busy = true);
    final permission = await _service.requestPermissions();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _permission = permission;
    });
    if (!permission.notificationsAllowed) {
      _snack('لم يُسمح بالإشعارات. فعّلها من إعدادات الجوال للتطبيق.');
      return;
    }
    await store.setPrayerAlertsEnabled(true);
    final count = await _service.reschedule(store);
    if (!mounted) return;
    _snack(
      'تم تفعيل التنبيهات لـ${ArabicUtils.toArabicDigits(count)} '
      'وقتاً خلال الأسبوعين القادمين.',
    );
  }

  Future<void> _test(ToolsStore store) async {
    final permission = await _service.requestPermissions();
    if (!mounted) return;
    setState(() => _permission = permission);
    if (!permission.notificationsAllowed) {
      _snack('لم يُسمح بالإشعارات. فعّلها من إعدادات الجوال للتطبيق.');
      return;
    }
    await _service.showTest(store);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).tools;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('تنبيهات الصلاة')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final enabled = store.prayerAlertsEnabled;
          final selected = store.alertPrayers;
          final today = PrayerService.today(store.location, DateTime.now());
          final timeOf = <String, String>{
            for (final slot in today.slots)
              PrayerService.keyOf(slot.prayer): PrayerService.formatTime(
                slot.time,
              ),
          };

          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: <Widget>[
              const SizedBox(height: 8),
              ToolCard(
                padding: EdgeInsets.zero,
                child: SwitchListTile(
                  value: enabled,
                  onChanged: _busy ? null : (value) => _toggle(store, value),
                  secondary: Icon(
                    enabled
                        ? Icons.notifications_active
                        : Icons.notifications_off_outlined,
                    color: scheme.secondary,
                  ),
                  title: const Text('تنبيه عند دخول وقت الصلاة'),
                  subtitle: Text(
                    'حسب توقيت ${store.location.label}، '
                    'ويعمل دون إنترنت',
                  ),
                ),
              ),
              const ToolSectionHeader(title: 'الصلوات'),
              ToolCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    for (final entry in PrayerService.prayerNames.entries)
                      CheckboxListTile(
                        value: selected.contains(entry.key),
                        onChanged: enabled
                            ? (value) => store.setAlertPrayer(
                                entry.key,
                                value ?? false,
                              )
                            : null,
                        title: Text(entry.value),
                        secondary: Text(
                          timeOf[entry.key] ?? '',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                  ],
                ),
              ),
              if (_permission != null && !_permission!.exactAllowed)
                const _Note(
                  icon: Icons.schedule,
                  text:
                      'لم يُسمح بالمنبّهات الدقيقة، فقد يتأخر التنبيه دقائق. '
                      'يمكنك السماح بها من إعدادات الجوال ← التطبيقات ← '
                      'مصحف تبيان ← المنبّهات والتذكيرات.',
                ),
              const _Note(
                icon: Icons.info_outline,
                text:
                    'في جوالات هواوي وشاومي وبعض الأنواع الأخرى: اسمح للتطبيق '
                    'بالتشغيل التلقائي وبالعمل في الخلفية من إعدادات البطارية، '
                    'حتى لا يوقف النظام التنبيهات.',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: OutlinedButton.icon(
                  onPressed: () => _test(store),
                  icon: const Icon(Icons.notifications_outlined),
                  label: const Text('جرّب التنبيه الآن'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: theme.textTheme.bodySmall?.color),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
        ],
      ),
    );
  }
}
