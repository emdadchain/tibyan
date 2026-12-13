import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:google_fonts/google_fonts.dart';

import 'core/app_scope.dart';
import 'core/app_settings.dart';
import 'core/theme.dart';
import 'screens/dedication_screen.dart';
import 'screens/root_shell.dart';
import 'services/api_service.dart';
import 'services/cache_service.dart';
import 'services/mushaf_font_service.dart';
import 'services/tools_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // خط Amiri مضمّن في assets/google_fonts فلا حاجة لتحميله من الإنترنت.
  GoogleFonts.config.allowRuntimeFetching = false;

  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final results = await Future.wait<Object>(<Future<Object>>[
    AppSettings.load(),
    CacheService.init(),
    ToolsStore.load(),
  ]);
  final settings = results[0] as AppSettings;
  final cache = results[1] as CacheService;
  final tools = results[2] as ToolsStore;
  final api = ApiService(cache);
  final fonts = MushafFontService();

  runApp(TibyanApp(settings: settings, api: api, fonts: fonts, tools: tools));
}

class TibyanApp extends StatelessWidget {
  const TibyanApp({
    super.key,
    required this.settings,
    required this.api,
    required this.fonts,
    required this.tools,
  });

  final AppSettings settings;
  final ApiService api;
  final MushafFontService fonts;
  final ToolsStore tools;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: settings,
      api: api,
      fonts: fonts,
      tools: tools,
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final isDark = settings.isDarkMode;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: isDark
                ? SystemUiOverlayStyle.light.copyWith(
                    statusBarColor: Colors.transparent,
                    systemNavigationBarColor: AppColors.darkBackground,
                  )
                : SystemUiOverlayStyle.dark.copyWith(
                    statusBarColor: Colors.transparent,
                    systemNavigationBarColor: AppColors.paper,
                  ),
            child: MaterialApp(
              title: 'مصحف تبيان',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: settings.themeMode,
              themeAnimationDuration: const Duration(milliseconds: 350),
              locale: const Locale('ar'),
              supportedLocales: const <Locale>[Locale('ar')],
              localizationsDelegates: const <LocalizationsDelegate<Object>>[
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              builder: (context, child) {
                // ضمان الاتجاه من اليمين لليسار في كل الشاشات والنوافذ،
                // مع تحديد تكبير خط النظام حتى لا يتشوه تصميم المصحف.
                final mediaQuery = MediaQuery.of(context);
                return MediaQuery(
                  data: mediaQuery.copyWith(
                    textScaler: mediaQuery.textScaler.clamp(
                      minScaleFactor: 0.9,
                      maxScaleFactor: 1.3,
                    ),
                  ),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: child ?? const SizedBox.shrink(),
                  ),
                );
              },
              home: settings.dedicationSeen
                  ? const RootShell()
                  : const DedicationScreen(firstLaunch: true),
            ),
          );
        },
      ),
    );
  }
}
