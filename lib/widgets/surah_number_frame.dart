import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/arabic_utils.dart';
import '../core/theme.dart';

/// رقم السورة داخل إطار زخرفي على شكل نجمة ثمانية (رُبع الحزب).
class SurahNumberFrame extends StatelessWidget {
  const SurahNumberFrame({super.key, required this.number, this.size = 48});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _OctagramPainter(
          strokeColor: AppColors.gold,
          fillColor: colorScheme.secondaryContainer.withValues(alpha: 0.45),
        ),
        child: Center(
          child: Text(
            ArabicUtils.toArabicDigits(number),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.primary,
                  fontSize: size * (number > 99 ? 0.28 : 0.33),
                  height: 1,
                ),
          ),
        ),
      ),
    );
  }
}

class _OctagramPainter extends CustomPainter {
  const _OctagramPainter({required this.strokeColor, required this.fillColor});

  final Color strokeColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outerRadius = size.shortestSide / 2 - 1.5;
    final innerRadius = outerRadius * 0.82;

    final starPath = Path();
    const points = 16;
    for (var i = 0; i < points; i++) {
      final radius = i.isEven ? outerRadius : innerRadius;
      final angle = (math.pi * 2 * i / points) - math.pi / 2;
      final point = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        starPath.moveTo(point.dx, point.dy);
      } else {
        starPath.lineTo(point.dx, point.dy);
      }
    }
    starPath.close();

    canvas.drawPath(starPath, Paint()..color = fillColor);
    canvas.drawPath(
      starPath,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(
      center,
      outerRadius * 0.62,
      Paint()
        ..color = strokeColor.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
  }

  @override
  bool shouldRepaint(covariant _OctagramPainter oldDelegate) {
    return oldDelegate.strokeColor != strokeColor ||
        oldDelegate.fillColor != fillColor;
  }
}
