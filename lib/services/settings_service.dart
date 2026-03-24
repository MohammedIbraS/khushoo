import 'package:shared_preferences/shared_preferences.dart';

const _prayers = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

const _defaultIqamaOffsets = {
  'Fajr': 20,
  'Dhuhr': 15,
  'Asr': 15,
  'Maghrib': 10,
  'Isha': 15,
};

/// Supported calculation methods (key → display name).
const calculationMethods = {
  'umm_al_qura': 'Umm Al-Qura (Saudi Arabia)',
  'karachi': 'Karachi (South Asia)',
  'north_america': 'ISNA (North America)',
  'egyptian': 'Egyptian',
  'muslim_world_league': 'Muslim World League',
  'kuwait': 'Kuwait',
};

class SettingsService {
  static final SettingsService _instance = SettingsService._internal();
  factory SettingsService() => _instance;
  SettingsService._internal();

  // ── Iqama offsets (minutes after adhan) ──────────────────────────────────

  Future<Map<String, int>> getIqamaOffsets() async {
    final prefs = await SharedPreferences.getInstance();
    final result = <String, int>{};
    for (final p in _prayers) {
      result[p] =
          prefs.getInt('iqama_offset_$p') ?? _defaultIqamaOffsets[p] ?? 15;
    }
    return result;
  }

  Future<void> setIqamaOffset(String prayer, int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('iqama_offset_$prayer', minutes);
  }

  // ── Adhan notification toggles ────────────────────────────────────────────

  Future<Map<String, bool>> getAdhanEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final p in _prayers)
        p: prefs.getBool('adhan_enabled_$p') ?? true,
    };
  }

  Future<void> setAdhanEnabled(String prayer, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('adhan_enabled_$prayer', enabled);
  }

  // ── Iqama notification toggles ────────────────────────────────────────────

  Future<Map<String, bool>> getIqamaEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final p in _prayers)
        p: prefs.getBool('iqama_enabled_$p') ?? true,
    };
  }

  Future<void> setIqamaEnabled(String prayer, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('iqama_enabled_$prayer', enabled);
  }

  // ── Mosque silence toggle ─────────────────────────────────────────────────

  Future<bool> getMosqueSilenceEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('mosque_silence_enabled') ?? true;
  }

  Future<void> setMosqueSilenceEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('mosque_silence_enabled', value);
  }

  // ── Calculation method ────────────────────────────────────────────────────

  Future<String> getCalculationMethod() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('calculation_method') ?? 'umm_al_qura';
  }

  Future<void> setCalculationMethod(String methodKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('calculation_method', methodKey);
  }

  // ── Adhan sound toggle ────────────────────────────────────────────────────

  Future<bool> getAdhanSoundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('adhan_sound_enabled') ?? true;
  }

  Future<void> setAdhanSoundEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('adhan_sound_enabled', value);
  }

  // ── Battery optimization prompt ───────────────────────────────────────────

  Future<bool> getBatteryPromptShown() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('battery_prompt_shown') ?? false;
  }

  Future<void> setBatteryPromptShown(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('battery_prompt_shown', value);
  }

  // ── Onboarding ────────────────────────────────────────────────────────────

  Future<bool> getOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('onboarding_complete') ?? false;
  }

  Future<void> setOnboardingComplete(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_complete', value);
  }
}
