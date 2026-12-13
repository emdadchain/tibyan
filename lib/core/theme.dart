import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// ألوان هوية تِبيان.
abstract final class AppColors {
  // الوضع النهاري
  static const Color paper = Color(0xFFFDFBF7);
  static const Color emerald = Color(0xFF1B5E20);
  static const Color emeraldLight = Color(0xFF4C8C4A);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldSoft = Color(0xFFF3E7C0);
  static const Color inkLight = Color(0xFF1F1B16);
  static const Color mutedLight = Color(0xFF6B655B);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color dividerLight = Color(0xFFE9E1CF);

  // الوضع الليلي
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkCard = Color(0xFF1E1E1E);
  static const Color darkText = Color(0xFFE0E0E0);
  static const Color mutedDark = Color(0xFF9E9E9E);
  static const Color emeraldOnDark = Color(0xFF81C784);
  static const Color dividerDark = Color(0xFF2C2C2C);
}

/// حدود وإعدادات حجم خط المصحف.
abstract final class QuranFontSize {
  static const double min = 18;
  static const double max = 42;
  static const double defaultSize = 26;
  static const double step = 2;
}

/// ثيمات التطبيق النهارية والليلية مع خط Amiri.
abstract final class AppTheme {
  static ThemeData get light => _build(
        brightness: Brightness.light,
        colorScheme: const ColorScheme(
          brightness: Brightness.light,
          primary: AppColors.emerald,
          onPrimary: Colors.white,
          primaryContainer: Color(0xFFDDEBD9),
          onPrimaryContainer: AppColors.emerald,
          secondary: AppColors.gold,
          onSecondary: AppColors.inkLight,
          secondaryContainer: AppColors.goldSoft,
          onSecondaryContainer: AppColors.inkLight,
          tertiary: AppColors.emeraldLight,
          onTertiary: Colors.white,
          error: Color(0xFFB3261E),
          onError: Colors.white,
          surface: AppColors.paper,
          onSurface: AppColors.inkLight,
          surfaceContainerLowest: AppColors.cardLight,
          surfaceContainerLow: Color(0xFFFAF6EE),
          surfaceContainer: Color(0xFFF6F0E3),
          surfaceContainerHigh: Color(0xFFF1E9D8),
          surfaceContainerHighest: Color(0xFFEDE3CE),
          onSurfaceVariant: AppColors.mutedLight,
          outline: Color(0xFFCFC3A8),
          outlineVariant: AppColors.dividerLight,
          shadow: Colors.black,
          scrim: Colors.black,
          inverseSurface: AppColors.inkLight,
          onInverseSurface: AppColors.paper,
          inversePrimary: AppColors.emeraldOnDark,
        ),
        scaffoldBackground: AppColors.paper,
        cardColor: AppColors.cardLight,
        textColor: AppColors.inkLight,
        mutedColor: AppColors.mutedLight,
        dividerColor: AppColors.dividerLight,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        colorScheme: const ColorScheme(
          brightness: Brightness.dark,
          primary: AppColors.emeraldOnDark,
          onPrimary: Color(0xFF0B2E0D),
          primaryContainer: AppColors.emerald,
          onPrimaryContainer: AppColors.darkText,
          secondary: AppColors.gold,
          onSecondary: Color(0xFF2B2205),
          secondaryContainer: Color(0xFF4A3D12),
          onSecondaryContainer: AppColors.goldSoft,
          tertiary: AppColors.emeraldLight,
          onTertiary: Colors.white,
          error: Color(0xFFF2B8B5),
          onError: Color(0xFF601410),
          surface: AppColors.darkBackground,
          onSurface: AppColors.darkText,
          surfaceContainerLowest: Color(0xFF0E0E0E),
          surfaceContainerLow: Color(0xFF1A1A1A),
          surfaceContainer: AppColors.darkCard,
          surfaceContainerHigh: Color(0xFF252525),
          surfaceContainerHighest: Color(0xFF2E2E2E),
          onSurfaceVariant: AppColors.mutedDark,
          outline: Color(0xFF555555),
          outlineVariant: AppColors.dividerDark,
          shadow: Colors.black,
          scrim: Colors.black,
          inverseSurface: AppColors.darkText,
          onInverseSurface: AppColors.darkBackground,
          inversePrimary: AppColors.emerald,
        ),
        scaffoldBackground: AppColors.darkBackground,
        cardColor: AppColors.darkCard,
        textColor: AppColors.darkText,
        mutedColor: AppColors.mutedDark,
        dividerColor: AppColors.dividerDark,
      );

  /// نمط نص الآيات بالرسم العثماني.
  static TextStyle quranTextStyle({
    required double fontSize,
    required Color color,
  }) {
    return GoogleFonts.amiri(
      fontSize: fontSize,
      height: 2.1,
      color: color,
      fontWeight: FontWeight.w400,
    );
  }

  /// نمط رقم الآية ﴿١﴾ بلون ذهبي.
  static TextStyle verseNumberStyle({required double fontSize}) {
    return GoogleFonts.amiri(
      fontSize: fontSize * 0.85,
      height: 2.1,
      color: AppColors.gold,
      fontWeight: FontWeight.w700,
    );
  }

  /// نمط البسملة في رأس السورة.
  static TextStyle bismillahStyle({
    required double fontSize,
    required Color color,
  }) {
    return GoogleFonts.amiri(
      fontSize: fontSize + 2,
      height: 1.9,
      color: color,
      fontWeight: FontWeight.w700,
    );
  }

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme colorScheme,
    required Color scaffoldBackground,
    required Color cardColor,
    required Color textColor,
    required Color mutedColor,
    required Color dividerColor,
  }) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
    );

    final textTheme = GoogleFonts.amiriTextTheme(base.textTheme).apply(
      bodyColor: textColor,
      displayColor: textColor,
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );

    return base.copyWith(
      scaffoldBackgroundColor: scaffoldBackground,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      dividerColor: dividerColor,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackground,
        foregroundColor: textColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: true,
        titleTextStyle: GoogleFonts.amiri(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: brightness == Brightness.light
              ? AppColors.emerald
              : AppColors.darkText,
        ),
        iconTheme: IconThemeData(color: colorScheme.primary),
        actionsIconTheme: IconThemeData(color: colorScheme.primary),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: brightness == Brightness.light ? 1 : 0,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: dividerColor),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        hintStyle: GoogleFonts.amiri(color: mutedColor, fontSize: 16),
        prefixIconColor: colorScheme.primary,
        suffixIconColor: mutedColor,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: dividerColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: dividerColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.secondary, width: 1.5),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: cardColor,
        showDragHandle: true,
        dragHandleColor: colorScheme.secondary,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle:
              GoogleFonts.amiri(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.primary,
          side: BorderSide(color: colorScheme.secondary),
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle:
              GoogleFonts.amiri(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: colorScheme.primary),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.primary,
        contentTextStyle: GoogleFonts.amiri(
          color: colorScheme.onPrimary,
          fontSize: 15,
        ),
        shape: shape,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: colorScheme.secondary,
        inactiveTrackColor: dividerColor,
        thumbColor: colorScheme.secondary,
        overlayColor: colorScheme.secondary.withValues(alpha: 0.15),
        trackHeight: 3,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
