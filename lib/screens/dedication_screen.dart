import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_scope.dart';
import '../core/theme.dart';
import 'root_shell.dart';

/// صفحة الإهداء والشكر بخط الرقعة، بألوان الشعار.
///
/// تظهر مرة واحدة فقط: عند أول فتح للتطبيق بعد تنزيله.
class DedicationScreen extends StatelessWidget {
  const DedicationScreen({super.key, this.firstLaunch = false});

  /// عند أول تشغيل يظهر زر «ابدأ» بدل زر الرجوع.
  final bool firstLaunch;

  static const String email = 'autoquickco@gmail.com';
  static const String signature = 'أبو محمد';
  static const String dateLine = 'الأحد ٤ رجب ١٤٤٨هـ\n١٣ ديسمبر ٢٠٢٦م';

  static const Color _navy = AppColors.navy;
  static const Color _gold = Color(0xFFD9B865);
  static const Color _cream = Color(0xFFF3EBD8);

  void _start(BuildContext context) {
    AppScope.of(context).settings.markDedicationSeen();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const RootShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    TextStyle ruqaa(double size, Color color, {double height = 1.9}) =>
        GoogleFonts.arefRuqaa(
          fontSize: size,
          color: color,
          height: height,
          decoration: TextDecoration.none,
        );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _navy,
      ),
      child: Scaffold(
        backgroundColor: _navy,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _gold.withValues(alpha: 0.7)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _gold.withValues(alpha: 0.3)),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 26,
                        vertical: 20,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight - 40,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Column(
                              children: <Widget>[
                                Image.asset(
                                  'assets/images/logo_gold.png',
                                  height: 120,
                                ),
                                const SizedBox(height: 18),
                                Text('إهداءٌ وشكر', style: ruqaa(34, _gold)),
                                const _GoldDivider(color: _gold),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              child: Column(
                                children: <Widget>[
                                  Text(
                                    'الحمد لله الذي بنعمته تتمّ الصالحات',
                                    textAlign: TextAlign.center,
                                    style: ruqaa(22, _gold),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'أشكر كلَّ من ساعدني على بناء هذا المشروع،\n'
                                    'وهو عنّي وعن والدي وأهلي.\n'
                                    'أسأل الله أن يجعله في موازين حسناتنا،\n'
                                    'وأن يكون شاهداً لنا لا علينا.',
                                    textAlign: TextAlign.center,
                                    style: ruqaa(22, _cream, height: 2.1),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              children: <Widget>[
                                const _GoldDivider(color: _gold),
                                Text(signature, style: ruqaa(30, _gold)),
                                Text(
                                  dateLine,
                                  textAlign: TextAlign.center,
                                  style: ruqaa(
                                    16,
                                    _cream.withValues(alpha: 0.8),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                SelectableText(
                                  email,
                                  textDirection: TextDirection.ltr,
                                  style: GoogleFonts.amiri(
                                    fontSize: 15,
                                    color: _cream.withValues(alpha: 0.75),
                                    letterSpacing: 0.4,
                                  ),
                                ),
                                const SizedBox(height: 22),
                                if (firstLaunch)
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _gold,
                                      foregroundColor: _navy,
                                      minimumSize: const Size(200, 50),
                                      shape: const StadiumBorder(),
                                    ),
                                    onPressed: () => _start(context),
                                    child: Text(
                                      'ابدأ القراءة',
                                      style: ruqaa(20, _navy, height: 1.2),
                                    ),
                                  )
                                else
                                  OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: _gold,
                                      side: const BorderSide(color: _gold),
                                      minimumSize: const Size(160, 46),
                                      shape: const StadiumBorder(),
                                    ),
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                    child: Text(
                                      'رجوع',
                                      style: ruqaa(18, _gold, height: 1.2),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// فاصل ذهبي بسيط تتوسطه نجمة صغيرة.
class _GoldDivider extends StatelessWidget {
  const _GoldDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget line() => Expanded(
      child: Container(height: 1, color: color.withValues(alpha: 0.5)),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 6),
      child: Row(
        children: <Widget>[
          line(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Transform.rotate(
              angle: 0.785398,
              child: Container(width: 8, height: 8, color: color),
            ),
          ),
          line(),
        ],
      ),
    );
  }
}
