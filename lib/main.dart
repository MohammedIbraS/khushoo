import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:mosque_silence/gen_l10n/app_localizations.dart';
import 'app_controller.dart';
import 'background/background_service.dart';
import 'services/notification_service.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await NotificationService().init();
  await initBackgroundService();

  final controller = await AppController.load();
  runApp(MosqueSilenceApp(controller: controller));
}

class MosqueSilenceApp extends StatelessWidget {
  final AppController controller;
  const MosqueSilenceApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => MaterialApp(
        title: 'Mosque Silence',
        debugShowCheckedModeBanner: false,
        locale: controller.locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en'),
          Locale('ar'),
        ],
        themeMode: controller.themeMode,
        theme: _lightTheme(),
        darkTheme: _darkTheme(),
        home: controller.onboardingComplete
            ? HomeScreen(controller: controller)
            : OnboardingScreen(controller: controller),
      ),
    );
  }

  static ThemeData _darkTheme() => ThemeData(
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: Colors.teal,
          secondary: Colors.tealAccent,
          surface: Color(0xFF1A2A3A),
          onSurface: Colors.white,
        ),
        scaffoldBackgroundColor: const Color(0xFF0D1B2A),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0D1B2A),
          elevation: 0,
          foregroundColor: Colors.white,
          titleTextStyle: TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        cardColor: const Color(0xFF1A2A3A),
        dividerColor: Colors.white12,
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected) ? Colors.teal : null),
          trackColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected)
                  ? Colors.teal.withValues(alpha: 0.5)
                  : null),
        ),
        sliderTheme: const SliderThemeData(
          activeTrackColor: Colors.teal,
          thumbColor: Colors.teal,
          inactiveTrackColor: Colors.white24,
        ),
        tabBarTheme: const TabBarThemeData(
          indicatorColor: Colors.teal,
          labelColor: Colors.teal,
          unselectedLabelColor: Colors.white54,
        ),
        useMaterial3: true,
      );

  static ThemeData _lightTheme() => ThemeData(
        brightness: Brightness.light,
        colorScheme: ColorScheme.light(
          primary: Colors.teal,
          secondary: Colors.teal.shade700,
          surface: Colors.white,
          onSurface: Colors.black87,
        ),
        scaffoldBackgroundColor: const Color(0xFFF0F4F8),
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.teal.shade700,
          elevation: 0,
          foregroundColor: Colors.white,
          titleTextStyle: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        cardColor: Colors.white,
        dividerColor: Colors.black12,
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected) ? Colors.teal : null),
          trackColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected)
                  ? Colors.teal.withValues(alpha: 0.5)
                  : null),
        ),
        sliderTheme: SliderThemeData(
          activeTrackColor: Colors.teal,
          thumbColor: Colors.teal,
          inactiveTrackColor: Colors.teal.withValues(alpha: 0.2),
        ),
        tabBarTheme: TabBarThemeData(
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
        ),
        useMaterial3: true,
      );
}
