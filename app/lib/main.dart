import 'dart:async';

import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/liturgical_calendar.dart';
import 'package:twelve_stars/logic/notification_service.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/time_helper.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/routing/app_router.dart';

export 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart'
    show AppEnvironment, AppScrollBehavior;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  mainCommon();
}

void mainCommon() {
  usePathUrlStrategy();
  GoRouter.optionURLReflectsImperativeAPIs = true;
  runApp(const TwelveStarsApp());
}

class AppConfig {
  static AppEnvironment environment = AppEnvironment.dev;
}

class TwelveStarsApp extends StatefulWidget {
  const TwelveStarsApp({super.key});

  static final ValueNotifier<AppThemeMode> themeNotifier =
      ValueNotifier<AppThemeMode>(AppThemeMode.marianBlue);

  @override
  State<TwelveStarsApp> createState() => _TwelveStarsAppState();
}

class _TwelveStarsAppState extends State<TwelveStarsApp>
    with WidgetsBindingObserver, UserSettingsStateMixin<TwelveStarsApp> {
  late final GoRouter _router = createAppRouter();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadThemeSetting();
    unawaited(
      NotificationService.syncAllNotifications().catchError((e, stack) {
        debugPrint(
          'Error during NotificationService.syncAllNotifications in initState: $e\n$stack',
        );
      }),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  void onUserSettingsChanged(UserSettings settings) {
    TwelveStarsApp.themeNotifier.value = settings.appThemeMode;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted &&
          TwelveStarsApp.themeNotifier.value == AppThemeMode.liturgical) {
        setState(() {});
      }
      unawaited(
        NotificationService.syncAllNotifications().catchError((e, stack) {
          debugPrint(
            'Error during NotificationService.syncAllNotifications in didChangeAppLifecycleState: $e\n$stack',
          );
        }),
      );
    }
  }

  Future<void> _loadThemeSetting() async {
    final settings = await ensureUserSettingsLoaded();
    TwelveStarsApp.themeNotifier.value = settings.appThemeMode;
  }

  Color _getSeedColor(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.liturgical:
        final today = LiturgicalCalendar.computeDay(TimeHelper.now());
        return today.colorWidget;
      case AppThemeMode.marianBlue:
      case AppThemeMode.system:
        return const Color(0xFF1E3A8A); // Marian Deep Blue
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: TwelveStarsApp.themeNotifier,
      builder: (context, themeMode, child) {
        return DynamicThemeBuilder(
          seedColor: _getSeedColor(themeMode),
          useDynamicColor: themeMode == AppThemeMode.system,
          builder: (context, lightTheme, darkTheme) {
            return MaterialApp.router(
              title: 'Twelve Stars',
              scrollBehavior: const AppScrollBehavior(),
              theme: lightTheme,
              darkTheme: darkTheme,
              routerConfig: _router,
              debugShowCheckedModeBanner: false,
            );
          },
        );
      },
    );
  }
}
