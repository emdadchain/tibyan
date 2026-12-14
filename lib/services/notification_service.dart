import 'dart:io' show Platform;
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'prayer_service.dart';
import 'tools_store.dart';

/// حالة أذونات التنبيه على الجهاز.
class AlertPermissionStatus {
  const AlertPermissionStatus({
    required this.notificationsAllowed,
    required this.exactAllowed,
  });

  final bool notificationsAllowed;

  /// هل يُسمح بالمنبّه الدقيق (حتى يصل التنبيه في الدقيقة نفسها).
  final bool exactAllowed;
}

/// جدولة تنبيهات مواقيت الصلاة محلياً على الجهاز دون إنترنت.
///
/// تُجدول تنبيهات الأيام القادمة دفعة واحدة، وتتجدد عند كل فتح للتطبيق
/// أو تغيير الموقع أو الإعدادات، فتبقى تعمل حتى لو لم يُفتح التطبيق
/// أسبوعين.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  /// عدد الأيام التي تُجدول تنبيهاتها مقدماً.
  static const int scheduleDays = 14;

  static const String _channelId = 'prayer_times';
  static const String _channelName = 'مواقيت الصلاة';
  static const String _icon = 'ic_stat_prayer';
  static const int _testId = 9999;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  Future<void> init() async {
    if (_ready || !_supported) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_icon),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (error) {
      debugPrint('تعذّر تهيئة التنبيهات: $error');
    }
  }

  NotificationDetails get _details => const NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'تنبيه عند دخول وقت كل صلاة',
      icon: _icon,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      color: Color(0xFF16264C),
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentSound: true,
      presentBanner: true,
      presentList: true,
    ),
  );

  /// يطلب إذن التنبيهات (وإذن المنبّه الدقيق على أندرويد).
  Future<AlertPermissionStatus> requestPermissions() async {
    await init();
    if (!_ready) {
      return const AlertPermissionStatus(
        notificationsAllowed: false,
        exactAllowed: false,
      );
    }
    final android = _android;
    if (android != null) {
      final allowed = await android.requestNotificationsPermission() ?? false;
      var exact = await android.canScheduleExactNotifications() ?? false;
      if (allowed && !exact) {
        await android.requestExactAlarmsPermission();
        exact = await android.canScheduleExactNotifications() ?? false;
      }
      return AlertPermissionStatus(
        notificationsAllowed: allowed,
        exactAllowed: exact,
      );
    }
    final ios = _ios;
    if (ios != null) {
      final allowed =
          await ios.requestPermissions(alert: true, sound: true) ?? false;
      return AlertPermissionStatus(
        notificationsAllowed: allowed,
        exactAllowed: true,
      );
    }
    return const AlertPermissionStatus(
      notificationsAllowed: false,
      exactAllowed: false,
    );
  }

  /// يلغي التنبيهات السابقة ويجدول الجديدة حسب الإعدادات والموقع.
  /// يرجع عدد التنبيهات المجدولة.
  Future<int> reschedule(ToolsStore store, {DateTime? now}) async {
    await init();
    if (!_ready) return 0;
    try {
      await _plugin.cancelAllPendingNotifications();
      if (!store.prayerAlertsEnabled) return 0;

      final alerts = PrayerService.upcomingAlerts(
        store.location,
        now ?? DateTime.now(),
        enabled: store.alertPrayers,
        days: scheduleDays,
      );
      final mode = await _scheduleMode();
      for (final alert in alerts) {
        await _plugin.zonedSchedule(
          id: alert.id,
          scheduledDate: tz.TZDateTime.from(alert.time.toUtc(), tz.UTC),
          notificationDetails: _details,
          androidScheduleMode: mode,
          title: titleFor(alert),
          body: bodyFor(alert, store.location),
        );
      }
      return alerts.length;
    } catch (error) {
      debugPrint('تعذّر جدولة تنبيهات الصلاة: $error');
      return 0;
    }
  }

  String? _lastSignature;

  /// يربط التنبيهات بالإعدادات: تُجدول الآن، ثم كلما تغيّر الموقع
  /// أو الصلوات المختارة أو مفتاح التفعيل.
  void attach(ToolsStore store) {
    if (!_supported) return;
    String signature() {
      final location = store.location;
      final prayers = store.alertPrayers.toList()..sort();
      return '${store.prayerAlertsEnabled}|${location.latitude}|'
          '${location.longitude}|${prayers.join(',')}';
    }

    _lastSignature = signature();
    reschedule(store);
    store.addListener(() {
      final current = signature();
      if (current == _lastSignature) return;
      _lastSignature = current;
      reschedule(store);
    });
  }

  /// يعرض تنبيهاً تجريبياً الآن.
  Future<void> showTest(ToolsStore store) async {
    await init();
    if (!_ready) return;
    await _plugin.show(
      id: _testId,
      title: 'تنبيه تجريبي من مصحف تبيان',
      body:
          'هكذا سيصلك التنبيه عند دخول وقت الصلاة في '
          '${store.location.label}',
      notificationDetails: _details,
    );
  }

  Future<AndroidScheduleMode> _scheduleMode() async {
    final exact = await _android?.canScheduleExactNotifications() ?? true;
    return exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  static String titleFor(PrayerAlert alert) => alert.key == 'sunrise'
      ? 'حان وقت الشروق'
      : 'حان الآن وقت صلاة ${alert.name}';

  static String bodyFor(PrayerAlert alert, SavedLocation location) {
    final time = PrayerService.formatTime(alert.time);
    if (alert.key == 'sunrise') {
      return 'خرج وقت صلاة الفجر ($time) • ${location.label}';
    }
    return '${alert.name} $time حسب توقيت ${location.label}';
  }
}
