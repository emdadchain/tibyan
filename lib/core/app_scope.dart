import 'package:flutter/widgets.dart';

import '../services/api_service.dart';
import '../services/mushaf_font_service.dart';
import '../services/tools_store.dart';
import 'app_settings.dart';

/// يوفّر الخدمات المشتركة لكل الشاشات دون حزم إدارة حالة إضافية.
///
/// الاستخدام: `AppScope.of(context).api` أو `AppScope.settingsOf(context)`.
/// الدالة `settingsOf` تُعيد بناء الواجهة تلقائياً عند تغيّر الإعدادات.
class AppScope extends InheritedNotifier<AppSettings> {
  const AppScope({
    super.key,
    required AppSettings settings,
    required this.api,
    required this.fonts,
    required this.tools,
    required super.child,
  }) : super(notifier: settings);

  final ApiService api;
  final MushafFontService fonts;
  final ToolsStore tools;

  AppSettings get settings => notifier!;

  /// وصول للخدمات بدون الاشتراك في إعادة البناء.
  static AppScope of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope غير موجود في شجرة الواجهات.');
    return scope!;
  }

  /// الإعدادات مع الاشتراك في إعادة البناء عند تغيّرها.
  static AppSettings settingsOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope غير موجود في شجرة الواجهات.');
    return scope!.settings;
  }
}
