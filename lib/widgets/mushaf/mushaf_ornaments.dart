import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/surah_glyphs.dart';
import '../../core/theme.dart';

/// ألوان صفحة المصحف في الوضعين النهاري والليلي.
class MushafPalette {
  const MushafPalette({
    required this.paper,
    required this.ink,
    required this.frame,
    required this.accent,
    required this.headerFill,
    required this.highlight,
  });

  final Color paper;
  final Color ink;
  final Color frame;
  final Color accent;
  final Color headerFill;
  final Color highlight;

  static const MushafPalette light = MushafPalette(
    paper: AppColors.paper,
    ink: Color(0xFF1A1712),
    frame: AppColors.navy,
    accent: AppColors.gold,
    headerFill: Color(0xFFF5EDD8),
    highlight: Color(0x55C9A24D),
  );

  static const MushafPalette dark = MushafPalette(
    paper: Color(0xFF0E1834),
    ink: AppColors.darkText,
    frame: AppColors.goldOnDark,
    accent: AppColors.gold,
    headerFill: Color(0xFF17264F),
    highlight: Color(0x44DDBE6E),
  );

  static MushafPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// نجمة ثمانية (خاتم) بحشوة وحدّ ذهبي ونقطة وسطى.
void paintOctagram(
  Canvas canvas,
  Offset center,
  double radius,
  Color fill,
  Color stroke,
  Color dot,
) {
  final path = Path();
  for (var i = 0; i < 16; i++) {
    final r = i.isEven ? radius : radius * 0.72;
    final a = math.pi * 2 * i / 16 - math.pi / 2;
    final p = Offset(center.dx + r * math.cos(a), center.dy + r * math.sin(a));
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  path.close();
  canvas
    ..drawPath(path, Paint()..color = fill)
    ..drawPath(
      path,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    )
    ..drawCircle(center, radius * 0.22, Paint()..color = dot);
}

/// ترويسة السورة: لوح بحدّين ذهبيين، وفي طرفيه خاتمان مزخرفان،
/// واسم السورة بخط المجمع في الوسط.
class SurahHeaderBox extends StatelessWidget {
  const SurahHeaderBox({
    super.key,
    required this.chapterId,
    required this.height,
    required this.palette,
  });

  final int chapterId;
  final double height;
  final MushafPalette palette;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SurahHeaderPainter(palette: palette),
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: height * 1.6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                SurahGlyphs.header(chapterId),
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: SurahGlyphs.fontFamily,
                  fontWeight: FontWeight.normal,
                  decoration: TextDecoration.none,
                  fontSize: height * 0.62,
                  height: 1.25,
                  color: palette.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SurahHeaderPainter extends CustomPainter {
  const _SurahHeaderPainter({required this.palette});

  final MushafPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      1,
      size.height * 0.08,
      size.width - 2,
      size.height * 0.84,
    );
    final radius = Radius.circular(size.height * 0.16);
    final rrect = RRect.fromRectAndRadius(rect, radius);

    canvas
      ..drawRRect(rrect, Paint()..color = palette.headerFill)
      ..drawRRect(
        rrect,
        Paint()
          ..color = palette.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      )
      ..drawRRect(
        rrect.deflate(3.2),
        Paint()
          ..color = palette.frame.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );

    // الخرطوشة الوسطى.
    final cartouche = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: rect.center,
        width: rect.width * 0.42,
        height: rect.height * 0.74,
      ),
      Radius.circular(rect.height),
    );
    canvas.drawRRect(
      cartouche,
      Paint()
        ..color = palette.accent.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // لوحا الطرفين: شبكة نجوم ثمانية بالأخضر والذهبي.
    final panelPaint = Paint()..color = palette.frame.withValues(alpha: 0.14);
    final cell = rect.height * 0.62;
    final cy = rect.center.dy;
    for (final isRight in <bool>[false, true]) {
      final panel = isRight
          ? Rect.fromLTRB(
              cartouche.right + 6,
              rect.top + 5,
              rect.right - 5,
              rect.bottom - 5,
            )
          : Rect.fromLTRB(
              rect.left + 5,
              rect.top + 5,
              cartouche.left - 6,
              rect.bottom - 5,
            );
      canvas
        ..save()
        ..clipRRect(RRect.fromRectAndRadius(panel, const Radius.circular(3)))
        ..drawRect(panel, panelPaint);
      final count = (panel.width / cell).floor().clamp(1, 12);
      final spacing = panel.width / count;
      for (var i = 0; i < count; i++) {
        final cx = panel.left + spacing * (i + 0.5);
        paintOctagram(
          canvas,
          Offset(cx, cy),
          cell * 0.42,
          palette.headerFill,
          palette.accent,
          palette.frame,
        );
        if (i < count - 1) {
          final dx = panel.left + spacing * (i + 1);
          final path = Path()
            ..moveTo(dx, cy - cell * 0.2)
            ..lineTo(dx + cell * 0.12, cy)
            ..lineTo(dx, cy + cell * 0.2)
            ..lineTo(dx - cell * 0.12, cy)
            ..close();
          canvas.drawPath(path, Paint()..color = palette.frame);
        }
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SurahHeaderPainter oldDelegate) =>
      oldDelegate.palette != palette;
}
