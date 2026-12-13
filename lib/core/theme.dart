import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// ألوان هوية تِبيان.
abstract final class AppColors {
  // الوضع النهاري
  static const Color paper = Color(0xFFFCF9F2);
  static const Color navy = Color(0xFF16264C);
  static const Color navyLight = Color(0xFF2E4478);
  static const Color gold = Color(0xFFC9A24D);
  static const Color goldSoft = Color(0xFFF2E7CB);
  static const Color inkLight = Color(0xFF1B1E28);
  static const Color mutedLight = Color(0xFF666A78);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color dividerLight = Color(0xFFE7DFCB);

  // الوضع الليلي
  static const Color darkBackground = Color(0xFF0B1430);
  static const Color darkCard = Color(0xFF14214A);
  static const Color darkText = Color(0xFFE8E3D6);
  static const Color mutedDark = Color(0xFF9CA4BA);
  static const Color goldOnDark = Color(0xFFDDBE6E);
  static const Color dividerDark = Color(0xFF24345F);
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
      primary: AppColors.navy,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFDCE2F0),
      onPrimaryContainer: AppColors.navy,
      secondary: AppColors.gold,
      onSecondary: AppColors.inkLight,
      secondaryContainer: AppColors.goldSoft,
      onSecondaryContainer: AppColors.inkLight,
      tertiary: AppColors.navyLight,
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
      inversePrimary: AppColors.goldOnDark,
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
      primary: AppColors.goldOnDark,
      onPrimary: Color(0xFF0B1430),
      primaryContainer: AppColors.navy,
      onPrimaryContainer: AppColors.darkText,
      secondary: AppColors.gold,
      onSecondary: Color(0xFF2B2205),
      secondaryContainer: Color(0xFF4A3D1C),
      onSecondaryContainer: AppColors.goldSoft,
      tertiary: AppColors.navyLight,
      onTertiary: Colors.white,
      error: Color(0xFFF2B8B5),
      onError: Color(0xFF601410),
      surface: AppColors.darkBackground,
      onSurface: AppColors.darkText,
      surfaceContainerLowest: Color(0xFF081026),
      surfaceContainerLow: Color(0xFF101B3C),
      surfaceContainer: AppColors.darkCard,
      surfaceContainerHigh: Color(0xFF1B2A57),
      surfaceContainerHighest: Color(0xFF223263),
      onSurfaceVariant: AppColors.mutedDark,
      outline: Color(0xFF4A5A85),
      outlineVariant: AppColors.dividerDark,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: AppColors.darkText,
      onInverseSurface: AppColors.darkBackground,
      inversePrimary: AppColors.navy,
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

    final textTheme = GoogleFonts.amiriTextTheme(base.textTheme)
        .apply(bodyColor: textColor, displayColor: textColor);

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
              ? AppColors.navy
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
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
          textStyle: GoogleFonts.amiri(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.primary,
          side: BorderSide(color: colorScheme.secondary),
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: GoogleFonts.amiri(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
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
