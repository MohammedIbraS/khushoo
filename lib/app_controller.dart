import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppController extends ChangeNotifier {
  static const _keyTheme = 'theme_mode';
  static const _keyLocale = 'locale';
  static const _keyOnboarding = 'onboarding_complete';

  ThemeMode _themeMode;
  Locale _locale;
  bool _onboardingComplete;

  AppController({
    ThemeMode themeMode = ThemeMode.dark,
    Locale locale = const Locale('ar'),
    bool onboardingComplete = false,
  })  : _themeMode = themeMode,
        _locale = locale,
        _onboardingComplete = onboardingComplete;

  ThemeMode get themeMode => _themeMode;
  Locale get locale => _locale;
  bool get onboardingComplete => _onboardingComplete;
  bool get isDark =>
      _themeMode == ThemeMode.dark ||
      (_themeMode == ThemeMode.system &&
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark);

  static Future<AppController> load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeStr = prefs.getString(_keyTheme) ?? 'dark';
    final localeStr = prefs.getString(_keyLocale) ?? 'ar';
    final onboarding = prefs.getBool(_keyOnboarding) ?? false;
    return AppController(
      themeMode: themeStr == 'light' ? ThemeMode.light : ThemeMode.dark,
      locale: Locale(localeStr),
      onboardingComplete: onboarding,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyTheme, mode == ThemeMode.light ? 'light' : 'dark');
  }

  Future<void> setLocale(Locale locale) async {
    _locale = locale;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLocale, locale.languageCode);
  }

  Future<void> completeOnboarding() async {
    _onboardingComplete = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboarding, true);
  }
}
