import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/arabic_utils.dart';
import '../../core/theme.dart';
import '../../services/location_service.dart';
import '../../services/prayer_service.dart';
import '../../services/tools_store.dart';
import 'adhkar_screen.dart';
import 'khatma_screen.dart';
import 'prayer_alerts_screen.dart';
import 'qibla_screen.dart';
import 'tasbih_screen.dart';
import 'tools_widgets.dart';

/// صفحة «أدوات المسلم»: الختمة، مواقيت الصلاة، الأذكار، السبحة، القبلة.
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final tools = AppScope.of(context).tools;
    return Scaffold(
      appBar: AppBar(title: const Text('أدوات المسلم')),
      body: ListenableBuilder(
        listenable: tools,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: <Widget>[
            ToolSectionHeader(
              title: 'الختمة',
              onMore: () => _push(context, const KhatmaScreen()),
            ),
            _KhatmaCard(
              plan: tools.khatma,
              onTap: () => _push(context, const KhatmaScreen()),
            ),
            const ToolSectionHeader(title: 'أوقات الصلاة'),
            _PrayerCard(store: tools),
            const ToolSectionHeader(title: 'الأذكار'),
            ToolCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  _ToolRow(
                    icon: Icons.wb_sunny_outlined,
                    iconColor: const Color(0xFFB8860B),
                    iconBackground: const Color(0xFFFFF3C4),
                    title: 'أذكار الصباح',
                    onTap: () => _push(
                      context,
                      const AdhkarScreen(category: AdhkarCategory.morning),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _ToolRow(
                    icon: Icons.nights_stay_outlined,
                    iconColor: Colors.white,
                    iconBackground: AppColors.navy,
                    title: 'أذكار المساء',
                    onTap: () => _push(
                      context,
                      const AdhkarScreen(category: AdhkarCategory.evening),
                    ),
                  ),
                ],
              ),
            ),
            const ToolSectionHeader(title: 'السبحة الصوتية'),
            ToolCard(
              padding: EdgeInsets.zero,
              child: _ToolRow(
                icon: Icons.mic_none_rounded,
                iconColor: Colors.white,
                iconBackground: Theme.of(context).colorScheme.primary,
                title: 'سبّح بصوتك والسبحة تعدّ معك',
                trailing: Text(
                  ArabicUtils.toArabicDigits(tools.tasbihTotal),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                ),
                onTap: () => _push(context, const TasbihScreen()),
              ),
            ),
            ToolSectionHeader(
              title: 'القبلة',
              onMore: () => _push(context, const QiblaScreen()),
            ),
            ToolCard(
              padding: EdgeInsets.zero,
              child: _ToolRow(
                icon: Icons.explore_outlined,
                iconColor: Colors.white,
                iconBackground: AppColors.navyLight,
                title: tools.location.isDefault
                    ? 'حدّد موقعك لمعرفة اتجاه القبلة'
                    : 'اتجاه القبلة: '
                          '${ArabicUtils.toArabicDigits(PrayerService.qiblaBearing(tools.location).round())}° '
                          'من الشمال',
                onTap: () => _push(context, const QiblaScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolRow extends StatelessWidget {
  const _ToolRow({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: iconBackground,
        child: Icon(icon, color: iconColor),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ?trailing,
          const SizedBox(width: 4),
          const Icon(Icons.chevron_left),
        ],
      ),
    );
  }
}

class _KhatmaCard extends StatelessWidget {
  const _KhatmaCard({required this.plan, required this.onTap});

  final KhatmaPlan? plan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plan = this.plan;
    if (plan == null) {
      return ToolCard(
        onTap: onTap,
        child: Row(
          children: <Widget>[
            Icon(Icons.auto_stories_outlined, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('ابدأ ختمة جديدة وحدّد مدتها، ونقسّمها لك أوراداً.'),
            ),
            const Icon(Icons.chevron_left),
          ],
        ),
      );
    }
    final now = DateTime.now();
    final behind = plan.daysBehind(now);
    final percent = (plan.currentWirdProgress * 100).round();
    return ToolCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'الختمة - ${PrayerService.hijriMonthName(plan.startDate)} '
            '${ArabicUtils.toArabicDigits(PrayerService.hijri(plan.startDate).hYear)}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  plan.isComplete
                      ? 'أتممت الختمة، تقبّل الله منك'
                      : 'اكتمال الورد رقم ${ArabicUtils.toArabicDigits(plan.currentWird)} '
                            'من ${ArabicUtils.toArabicDigits(plan.days)}',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              Text(
                '${ArabicUtils.toArabicDigits(percent)}٪',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: plan.currentWirdProgress,
              minHeight: 6,
              color: theme.colorScheme.primary,
              backgroundColor: theme.dividerColor,
            ),
          ),
          if (behind > 0) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              KhatmaPlan.behindMessage(behind),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// بطاقة مواقيت الصلاة مع عدّاد تنازلي يتحدّث كل ثانية.
class _PrayerCard extends StatefulWidget {
  const _PrayerCard({required this.store});

  final ToolsStore store;

  @override
  State<_PrayerCard> createState() => _PrayerCardState();
}

class _PrayerCardState extends State<_PrayerCard> {
  Timer? _timer;
  DateTime _now = DateTime.now();
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final error = await LocationService.updateLocation(widget.store);
    if (!mounted) {
      return;
    }
    setState(() => _locating = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(error ?? 'تم تحديث موقعك ومواقيت الصلاة.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final location = widget.store.location;
    final day = PrayerService.today(location, _now);
    final next = day.next;
    final hijri = PrayerService.hijri(_now);

    return ToolCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    next.name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: scheme.secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    PrayerService.formatTime(next.time),
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
              Container(
                width: 1.5,
                height: 52,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                color: theme.dividerColor,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    ArabicUtils.toArabicDigits(hijri.hDay),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: scheme.secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    hijri.getLongMonthName(),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text('بعد', style: theme.textTheme.bodySmall),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      PrayerService.formatCountdown(next.time.difference(_now)),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: scheme.secondary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              for (final slot in day.slots)
                Expanded(
                  child: _PrayerSlotChip(
                    name: slot.name,
                    time: PrayerService.formatTime(slot.time)
                        .replaceAll(RegExp(r'\s?[صم]$'), ''),
                    active:
                        slot.prayer == next.prayer &&
                        slot.time.day == next.time.day,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Icon(
                Icons.place_outlined,
                size: 18,
                color: theme.textTheme.bodySmall?.color,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  location.isDefault
                      ? '${location.label} (افتراضي) · تقويم أم القرى'
                      : '${location.label} · تقويم أم القرى',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              IconButton(
                tooltip: 'تنبيهات الصلاة',
                visualDensity: VisualDensity.compact,
                color: scheme.secondary,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrayerAlertsScreen(),
                  ),
                ),
                icon: Icon(
                  widget.store.prayerAlertsEnabled
                      ? Icons.notifications_active
                      : Icons.notifications_none,
                ),
              ),
              _locating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : TextButton.icon(
                      onPressed: _locate,
                      icon: const Icon(Icons.my_location, size: 18),
                      label: Text(location.isDefault ? 'حدّد موقعي' : 'تحديث'),
                    ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrayerSlotChip extends StatelessWidget {
  const _PrayerSlotChip({
    required this.name,
    required this.time,
    required this.active,
  });

  final String name;
  final String time;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = active ? Colors.white : theme.textTheme.bodyMedium?.color;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: active ? scheme.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: <Widget>[
          Text(
            name,
            maxLines: 1,
            style: theme.textTheme.bodySmall?.copyWith(
              color: fg,
              fontWeight: active ? FontWeight.w700 : null,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              time,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
