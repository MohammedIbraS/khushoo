import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mosque_silence/gen_l10n/app_localizations.dart';
import 'package:permission_handler/permission_handler.dart';
import '../app_controller.dart';
import '../services/settings_service.dart';
import '../services/ringer_service.dart';

const _prayers = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
const _arabicNames = {
  'Fajr': 'الفجر',
  'Dhuhr': 'الظهر',
  'Asr': 'العصر',
  'Maghrib': 'المغرب',
  'Isha': 'العشاء',
};

class SettingsScreen extends StatefulWidget {
  final AppController controller;
  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _settings = SettingsService();
  final _ringer = RingerService();

  Map<String, int> _iqamaOffsets = {};
  Map<String, bool> _adhanEnabled = {};
  Map<String, bool> _iqamaEnabled = {};
  bool _mosqueSilenceEnabled = true;
  bool _hasDndPerm = false;
  bool _adhanSoundEnabled = true;
  bool _batteryExcluded = false;
  String _calculationMethod = 'umm_al_qura';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final offsets = await _settings.getIqamaOffsets();
    final adhan = await _settings.getAdhanEnabled();
    final iqama = await _settings.getIqamaEnabled();
    final silence = await _settings.getMosqueSilenceEnabled();
    final dnd = await _ringer.hasDndPermission();
    final sound = await _settings.getAdhanSoundEnabled();
    final method = await _settings.getCalculationMethod();
    final battery =
        await Permission.ignoreBatteryOptimizations.status;
    if (mounted) {
      setState(() {
        _iqamaOffsets = offsets;
        _adhanEnabled = adhan;
        _iqamaEnabled = iqama;
        _mosqueSilenceEnabled = silence;
        _hasDndPerm = dnd;
        _adhanSoundEnabled = sound;
        _calculationMethod = method;
        _batteryExcluded = battery.isGranted;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _sectionHeader(l10n.appearance, cs),
                _buildAppearanceCard(l10n, cs),
                const SizedBox(height: 20),
                _sectionHeader(l10n.mosqueDetection, cs),
                _buildSilenceCard(l10n, cs),
                const SizedBox(height: 20),
                _sectionHeader(l10n.calculationMethod, cs),
                _buildCalculationMethodCard(l10n, cs),
                const SizedBox(height: 20),
                _sectionHeader(l10n.prayerNotifications, cs),
                _buildAdhanSoundCard(l10n, cs),
                const SizedBox(height: 10),
                ..._prayers.map((p) => _buildPrayerCard(p, l10n, cs)),
              ],
            ),
    );
  }

  Widget _sectionHeader(String title, ColorScheme cs) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        child: Text(
          title.toUpperCase(),
          style: TextStyle(
            color: cs.onSurface.withValues(alpha: 0.35),
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.4,
          ),
        ),
      );

  Widget _buildAppearanceCard(AppLocalizations l10n, ColorScheme cs) {
    final isDark = widget.controller.themeMode == ThemeMode.dark;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          ListTile(
            leading: Icon(
              isDark ? Icons.dark_mode : Icons.light_mode,
              color: cs.primary,
            ),
            title: Text(l10n.themeMode,
                style: TextStyle(color: cs.onSurface)),
            trailing: SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text(l10n.themeDark),
                  icon: const Icon(Icons.dark_mode, size: 16),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text(l10n.themeLight),
                  icon: const Icon(Icons.light_mode, size: 16),
                ),
              ],
              selected: {widget.controller.themeMode},
              onSelectionChanged: (s) {
                HapticFeedback.lightImpact();
                widget.controller.setThemeMode(s.first);
              },
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          Divider(color: cs.onSurface.withValues(alpha: 0.05), height: 1, indent: 16, endIndent: 16),
          ListTile(
            leading: Icon(Icons.language, color: cs.primary),
            title: Text(l10n.language,
                style: TextStyle(color: cs.onSurface)),
            trailing: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'ar', label: Text('عربي')),
                ButtonSegment(value: 'en', label: Text('EN')),
              ],
              selected: {widget.controller.locale.languageCode},
              onSelectionChanged: (s) {
                HapticFeedback.lightImpact();
                widget.controller.setLocale(Locale(s.first));
              },
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSilenceCard(AppLocalizations l10n, ColorScheme cs) {
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          SwitchListTile(
            title: Text(l10n.autoSilenceInMosques,
                style: TextStyle(color: cs.onSurface)),
            subtitle: Text(l10n.autoSilenceDescription,
                style: TextStyle(
                    color: cs.onSurface.withValues(alpha: 0.6),
                    fontSize: 12)),
            value: _mosqueSilenceEnabled,
            onChanged: (v) async {
              HapticFeedback.lightImpact();
              await _settings.setMosqueSilenceEnabled(v);
              setState(() => _mosqueSilenceEnabled = v);
            },
          ),
          Divider(color: cs.onSurface.withValues(alpha: 0.05), height: 1, indent: 16, endIndent: 16),
          ListTile(
            title: Text(l10n.dndPermission,
                style: TextStyle(color: cs.onSurface)),
            subtitle: Text(
              _hasDndPerm ? l10n.dndGranted : l10n.dndNotGranted,
              style: TextStyle(
                color: _hasDndPerm ? Colors.green : Colors.orange,
                fontSize: 12,
              ),
            ),
            trailing: _hasDndPerm
                ? const Icon(Icons.check_circle, color: Colors.green)
                : const Icon(Icons.warning_amber_rounded,
                    color: Colors.orange),
            onTap: _hasDndPerm
                ? null
                : () async {
                    await _ringer.requestDndPermission();
                    final granted = await _ringer.hasDndPermission();
                    setState(() => _hasDndPerm = granted);
                  },
          ),
          Divider(color: cs.onSurface.withValues(alpha: 0.05), height: 1, indent: 16, endIndent: 16),
          ListTile(
            title: Text(l10n.batteryOptimization,
                style: TextStyle(color: cs.onSurface)),
            subtitle: Text(
              _batteryExcluded
                  ? l10n.batteryGranted
                  : l10n.batteryNotGranted,
              style: TextStyle(
                color: _batteryExcluded ? Colors.green : Colors.orange,
                fontSize: 12,
              ),
            ),
            trailing: _batteryExcluded
                ? const Icon(Icons.check_circle, color: Colors.green)
                : const Icon(Icons.battery_alert, color: Colors.orange),
            onTap: _batteryExcluded
                ? null
                : () async {
                    await Permission.ignoreBatteryOptimizations.request();
                    final status =
                        await Permission.ignoreBatteryOptimizations.status;
                    setState(() => _batteryExcluded = status.isGranted);
                  },
          ),
        ],
      ),
    );
  }

  Widget _buildCalculationMethodCard(AppLocalizations l10n, ColorScheme cs) {
    final methods = {
      'umm_al_qura': l10n.calcMethodUmmAlQura,
      'karachi': l10n.calcMethodKarachi,
      'north_america': l10n.calcMethodIsna,
      'egyptian': l10n.calcMethodEgyptian,
      'muslim_world_league': l10n.calcMethodMwl,
      'kuwait': l10n.calcMethodKuwait,
    };

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: DropdownButton<String>(
        value: _calculationMethod,
        isExpanded: true,
        underline: const SizedBox(),
        dropdownColor: cs.surface,
        style: TextStyle(color: cs.onSurface),
        items: methods.entries
            .map((e) => DropdownMenuItem(
                  value: e.key,
                  child: Text(e.value,
                      style: TextStyle(color: cs.onSurface, fontSize: 14)),
                ))
            .toList(),
        onChanged: (val) async {
          if (val == null) return;
          HapticFeedback.lightImpact();
          await _settings.setCalculationMethod(val);
          setState(() => _calculationMethod = val);
        },
      ),
    );
  }

  Widget _buildAdhanSoundCard(AppLocalizations l10n, ColorScheme cs) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: SwitchListTile(
        secondary: Icon(Icons.music_note, color: cs.primary),
        title: Text(l10n.adhanSound,
            style: TextStyle(color: cs.onSurface)),
        subtitle: Text(l10n.adhanSoundDesc,
            style: TextStyle(
                color: cs.onSurface.withValues(alpha: 0.6),
                fontSize: 12)),
        value: _adhanSoundEnabled,
        onChanged: (v) async {
          HapticFeedback.lightImpact();
          await _settings.setAdhanSoundEnabled(v);
          setState(() => _adhanSoundEnabled = v);
        },
      ),
    );
  }

  Widget _buildPrayerCard(
      String prayer, AppLocalizations l10n, ColorScheme cs) {
    final offset = _iqamaOffsets[prayer] ?? 15;
    final adhan = _adhanEnabled[prayer] ?? true;
    final iqama = _iqamaEnabled[prayer] ?? true;
    final arabic = _arabicNames[prayer] ?? prayer;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Text('$arabic  ',
                    style:
                        TextStyle(color: cs.onSurface, fontSize: 16)),
                Text(prayer,
                    style: TextStyle(
                        color: cs.onSurface.withValues(alpha: 0.5),
                        fontSize: 14)),
              ],
            ),
          ),
          Divider(
              color: cs.onSurface.withValues(alpha: 0.08), height: 1),
          SwitchListTile(
            dense: true,
            title: Text(l10n.adhanNotification,
                style: TextStyle(
                    color: cs.onSurface.withValues(alpha: 0.8),
                    fontSize: 14)),
            value: adhan,
            onChanged: (v) async {
              HapticFeedback.lightImpact();
              await _settings.setAdhanEnabled(prayer, v);
              setState(() => _adhanEnabled[prayer] = v);
            },
          ),
          SwitchListTile(
            dense: true,
            title: Text(l10n.iqamaNotification,
                style: TextStyle(
                    color: cs.onSurface.withValues(alpha: 0.8),
                    fontSize: 14)),
            value: iqama,
            onChanged: (v) async {
              HapticFeedback.lightImpact();
              await _settings.setIqamaEnabled(prayer, v);
              setState(() => _iqamaEnabled[prayer] = v);
            },
          ),
          if (iqama) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(l10n.iqamaOffset(offset),
                      style: TextStyle(
                          color: cs.onSurface.withValues(alpha: 0.6),
                          fontSize: 13)),
                ],
              ),
            ),
            Slider(
              value: offset.toDouble(),
              min: 5,
              max: 30,
              divisions: 5,
              label: '$offset min',
              onChanged: (v) =>
                  setState(() => _iqamaOffsets[prayer] = v.toInt()),
              onChangeEnd: (v) =>
                  _settings.setIqamaOffset(prayer, v.toInt()),
            ),
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
