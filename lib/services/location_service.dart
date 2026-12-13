import 'package:geolocator/geolocator.dart';

import '../core/arabic_utils.dart';
import 'tools_store.dart';

/// نتيجة محاولة تحديد الموقع: رسالة خطأ عربية أو لا شيء عند النجاح.
typedef LocationResult = String?;

/// تحديد موقع المستخدم مرة واحدة وحفظه لاستخدامه دون إنترنت.
abstract final class LocationService {
  static Future<LocationResult> updateLocation(ToolsStore store) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return 'خدمة الموقع مغلقة في جهازك. فعّلها ثم أعد المحاولة.';
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return 'لم يُسمح بالوصول إلى الموقع، لذا نستخدم مواقيت مكة المكرمة.';
      }
      if (permission == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
        return 'إذن الموقع مرفوض. اسمح به من إعدادات التطبيق.';
      }

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 20),
          ),
        );
      } on Exception {
        position = await Geolocator.getLastKnownPosition();
      }
      if (position == null) {
        return 'تعذّر تحديد موقعك الآن. حاول مرة أخرى في مكان مفتوح.';
      }

      final lat = position.latitude.toStringAsFixed(2);
      final lng = position.longitude.toStringAsFixed(2);
      await store.setLocation(
        position.latitude,
        position.longitude,
        'موقعي (${ArabicUtils.toArabicDigits(lat)}، '
        '${ArabicUtils.toArabicDigits(lng)})',
      );
      return null;
    } on Exception {
      return 'تعذّر تحديد موقعك. تأكد من إذن الموقع ثم أعد المحاولة.';
    }
  }
}
