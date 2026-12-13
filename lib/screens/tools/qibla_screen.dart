import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/app_scope.dart';
import '../../core/arabic_utils.dart';
import '../../core/theme.dart';
import '../../services/location_service.dart';
import '../../services/prayer_service.dart';

/// بوصلة القبلة: تحسب اتجاه الجوال من مستشعرَي المغناطيس والتسارع،
/// وتعرض اتجاه الكعبة المحسوب من موقع المستخدم.
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  static const double _alignTolerance = 4;
  static const double _smoothing = 0.15;

  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<MagnetometerEvent>? _magSub;

  List<double>? _gravity;
  List<double>? _magnetic;

  /// المتوسط المتحرك لاتجاه الجوال (جيب وجيب تمام لتفادي القفز عند ٣٦٠°).
  double _sin = 0;
  double _cos = 1;
  double? _heading;
  bool _sensorError = false;
  bool _wasAligned = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _accelSub =
        accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
            .listen(
              (e) => _gravity = <double>[e.x, e.y, e.z],
              onError: (Object _) => _markSensorError(),
              cancelOnError: true,
            );
    _magSub = magnetometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .listen(
          (e) {
            _magnetic = <double>[e.x, e.y, e.z];
            _update();
          },
          onError: (Object _) => _markSensorError(),
          cancelOnError: true,
        );
  }

  @override
  void dispose() {
    _accelSub?.cancel();
    _magSub?.cancel();
    super.dispose();
  }

  void _markSensorError() {
    if (mounted) {
      setState(() => _sensorError = true);
    }
  }

  /// يحسب السمت كما في `SensorManager.getRotationMatrix` على أندرويد.
  void _update() {
    final a = _gravity;
    final e = _magnetic;
    if (a == null || e == null) {
      return;
    }
    var hx = e[1] * a[2] - e[2] * a[1];
    var hy = e[2] * a[0] - e[0] * a[2];
    var hz = e[0] * a[1] - e[1] * a[0];
    final normH = math.sqrt(hx * hx + hy * hy + hz * hz);
    if (normH < 0.1) {
      return;
    }
    hx /= normH;
    hy /= normH;
    hz /= normH;
    final normA = math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2]);
    if (normA == 0) {
      return;
    }
    final ax = a[0] / normA;
    final az = a[2] / normA;
    final my = az * hx - ax * hz;
    final azimuth = math.atan2(hy, my);

    _sin += (math.sin(azimuth) - _sin) * _smoothing;
    _cos += (math.cos(azimuth) - _cos) * _smoothing;
    final degrees = (math.atan2(_sin, _cos) * 180 / math.pi + 360) % 360;
    if (mounted) {
      setState(() => _heading = degrees);
    }
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final error = await LocationService.updateLocation(
      AppScope.of(context).tools,
    );
    if (!mounted) {
      return;
    }
    setState(() => _locating = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(error ?? 'تم تحديث موقعك واتجاه القبلة.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tools = AppScope.of(context).tools;

    return Scaffold(
      appBar: AppBar(title: const Text('القبلة')),
      body: ListenableBuilder(
        listenable: tools,
        builder: (context, _) {
          final location = tools.location;
          final qibla = PrayerService.qiblaBearing(location);
          final heading = _heading;
          final diff = heading == null
              ? null
              : ((qibla - heading + 540) % 360) - 180;
          final aligned = diff != null && diff.abs() <= _alignTolerance;
          if (aligned && !_wasAligned) {
            HapticFeedback.mediumImpact();
          }
          _wasAligned = aligned;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              Text(
                location.isDefault
                    ? 'حدّد موقعك لمعرفة اتجاه القبلة بدقة'
                    : 'اتجاه القبلة ${ArabicUtils.toArabicDigits(qibla.round())}° من الشمال',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                location.isDefault
                    ? 'الاتجاه المعروض الآن محسوب من ${location.label}.'
                    : location.label,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              AspectRatio(
                aspectRatio: 1,
                child: _sensorError
                    ? Center(
                        child: Text(
                          'جهازك لا يحتوي على بوصلة. وجّه نفسك بزاوية '
                          '${ArabicUtils.toArabicDigits(qibla.round())}° '
                          'من الشمال.',
                          textAlign: TextAlign.center,
                        ),
                      )
                    : CustomPaint(
                        painter: _CompassPainter(
                          heading: heading ?? 0,
                          qibla: qibla,
                          aligned: aligned,
                          ring: theme.dividerColor,
                          ink: theme.textTheme.bodyLarge?.color ?? Colors.black,
                          accent: scheme.secondary,
                          primary: scheme.primary,
                          textDirection: Directionality.of(context),
                          labelStyle:
                              theme.textTheme.titleMedium ?? const TextStyle(),
                        ),
                      ),
              ),
              const SizedBox(height: 20),
              Text(
                heading == null
                    ? 'جارٍ قراءة البوصلة… حرّك الجوال على شكل رقم ٨ لمعايرتها.'
                    : aligned
                    ? 'أنت باتجاه القبلة'
                    : diff! > 0
                    ? 'استدر يميناً ${ArabicUtils.toArabicDigits(diff.round())}°'
                    : 'استدر يساراً ${ArabicUtils.toArabicDigits(diff.abs().round())}°',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: aligned ? scheme.primary : null,
                  fontWeight: aligned ? FontWeight.w700 : null,
                  fontSize: heading == null ? 17 : null,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'ضع الجوال مسطحاً وأبعده عن المعادن والأجهزة الكهربائية.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Center(
                child: _locating
                    ? const CircularProgressIndicator()
                    : OutlinedButton.icon(
                        onPressed: _locate,
                        icon: const Icon(Icons.my_location),
                        label: Text(
                          location.isDefault ? 'حدّد موقعي' : 'تحديث الموقع',
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  _CompassPainter({
    required this.heading,
    required this.qibla,
    required this.aligned,
    required this.ring,
    required this.ink,
    required this.accent,
    required this.primary,
    required this.textDirection,
    required this.labelStyle,
  });

  final double heading;
  final double qibla;
  final bool aligned;
  final Color ring;
  final Color ink;
  final Color accent;
  final Color primary;
  final TextDirection textDirection;
  final TextStyle labelStyle;

  static double _rad(double deg) => deg * math.pi / 180;

  void _label(Canvas canvas, String text, Offset at, Color color, double size) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: labelStyle.copyWith(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
      textDirection: textDirection,
    )..layout();
    painter.paint(canvas, at - Offset(painter.width / 2, painter.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 8;

    // المؤشر الثابت أعلى البوصلة (اتجاه مقدّمة الجوال).
    final pointer = Path()
      ..moveTo(center.dx, center.dy - radius - 6)
      ..lineTo(center.dx - 10, center.dy - radius + 14)
      ..lineTo(center.dx + 10, center.dy - radius + 14)
      ..close();
    canvas.drawPath(pointer, Paint()..color = aligned ? primary : ink);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(_rad(-heading));

    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = aligned ? primary : ring,
    );
    for (var deg = 0; deg < 360; deg += 10) {
      final major = deg % 90 == 0;
      final p1 = Offset.fromDirection(_rad(deg - 90.0), radius - 2);
      final p2 = Offset.fromDirection(
        _rad(deg - 90.0),
        radius - (major ? 18 : 10),
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = ink.withValues(alpha: major ? 0.9 : 0.4)
          ..strokeWidth = major ? 2.5 : 1.2,
      );
    }
    const labels = <int, String>{0: 'ش', 90: 'ق', 180: 'ج', 270: 'غ'};
    labels.forEach((deg, text) {
      _label(
        canvas,
        text,
        Offset.fromDirection(_rad(deg - 90.0), radius - 34),
        deg == 0 ? Colors.red.shade700 : ink,
        18,
      );
    });

    // سهم القبلة.
    final qiblaDir = _rad(qibla - 90);
    final tip = Offset.fromDirection(qiblaDir, radius - 46);
    canvas.drawLine(
      Offset.zero,
      tip,
      Paint()
        ..color = accent
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset.zero, 8, Paint()..color = accent);

    // رمز الكعبة: مربع داكن بحزام ذهبي.
    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(_rad(heading));
    final kaaba = Rect.fromCenter(center: Offset.zero, width: 30, height: 30);
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaaba, const Radius.circular(4)),
      Paint()..color = const Color(0xFF1A1A1A),
    );
    canvas.drawRect(
      Rect.fromLTWH(kaaba.left, kaaba.top + 7, kaaba.width, 4),
      Paint()..color = AppColors.gold,
    );
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(_CompassPainter old) =>
      old.heading != heading ||
      old.qibla != qibla ||
      old.aligned != aligned ||
      old.ink != ink;
}
