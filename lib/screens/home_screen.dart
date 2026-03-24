import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';
import 'package:mosque_silence/gen_l10n/app_localizations.dart';
import 'package:permission_handler/permission_handler.dart';
import '../app_controller.dart';
import '../models/prayer_times_model.dart';
import '../services/prayer_service.dart';
import '../services/geofence_service.dart';
import '../services/settings_service.dart';
import '../services/notification_service.dart';
import 'mosques_screen.dart';
import 'settings_screen.dart';
import 'qibla_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppController controller;
  const HomeScreen({super.key, required this.controller});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  PrayerTimesModel? _prayerTimes;
  String? _mosqueName;
  bool _isInsideMosque = false;
  Timer? _countdownTimer;
  Duration _timeToNext = Duration.zero;
  PrayerEntry? _nextPrayer;
  bool _locationGranted = false;
  bool _loadingLocation = true;
  Position? _lastPosition;
  String? _lastWidgetPrayerName;

  final _prayerService = PrayerService();
  final _settingsService = SettingsService();
  final _notificationService = NotificationService();
  final _geofenceService = GeofenceService();

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final granted = await GeofenceService.requestLocationPermission();
    setState(() {
      _locationGranted = granted;
      _loadingLocation = false;
    });
    if (!granted) return;
    await _notificationService.requestPermissions();
    await _promptBatteryOptimization();
    await _loadPrayerTimes();
    await _checkMosqueStatus();
    _startCountdownTimer();
  }

  Future<void> _promptBatteryOptimization() async {
    final shown = await _settingsService.getBatteryPromptShown();
    if (shown) return;
    final status = await Permission.ignoreBatteryOptimizations.status;
    if (!status.isGranted) {
      await Permission.ignoreBatteryOptimizations.request();
    }
    await _settingsService.setBatteryPromptShown(true);
  }

  Future<void> _loadPrayerTimes() async {
    try {
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 15),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }
      if (pos == null) return;
      _lastPosition = pos;
      final methodKey = await _settingsService.getCalculationMethod();
      final times = _prayerService.calculate(
          latitude: pos.latitude,
          longitude: pos.longitude,
          methodKey: methodKey);

      if (mounted) setState(() => _prayerTimes = times);
      _updateNextPrayer();

      _scheduleNotifications(pos, methodKey);
    } catch (_) {}
  }

  Future<void> _scheduleNotifications(Position pos, String methodKey) async {
    try {
      final offsets = await _settingsService.getIqamaOffsets();
      final adhanEnabled = await _settingsService.getAdhanEnabled();
      final iqamaEnabled = await _settingsService.getIqamaEnabled();
      final adhanSound = await _settingsService.getAdhanSoundEnabled();
      final days = _prayerService.calculateRange(
          latitude: pos.latitude,
          longitude: pos.longitude,
          days: 3,
          methodKey: methodKey);
      await _notificationService.schedulePrayerNotifications(days,
          iqamaOffsets: offsets,
          adhanEnabled: adhanEnabled,
          iqamaEnabled: iqamaEnabled,
          adhanSoundEnabled: adhanSound);
    } catch (_) {}
  }

  Future<void> _checkMosqueStatus() async {
    try {
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 10),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }
      if (pos == null) return;
      _lastPosition = pos;
      await _geofenceService.onLocationUpdate(pos);
      if (mounted) {
        setState(() {
          _isInsideMosque = _geofenceService.isInsideMosque;
          _mosqueName = _geofenceService.currentMosque?.name;
        });
        _pushWidgetUpdate();
      }
    } catch (_) {}
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer =
        Timer.periodic(const Duration(seconds: 1), (_) => _updateNextPrayer());
  }

  void _updateNextPrayer() {
    if (_prayerTimes == null) return;
    final next = _prayerTimes!.nextPrayer();
    if (next == null) return;
    final remaining = next.time.difference(DateTime.now());
    if (mounted) {
      setState(() {
        _nextPrayer = next;
        _timeToNext = remaining.isNegative ? Duration.zero : remaining;
      });
    }
    final prayerName = '${next.arabicName}  •  ${next.name}';
    if (prayerName != _lastWidgetPrayerName) {
      _lastWidgetPrayerName = prayerName;
      HomeWidget.saveWidgetData('widget_prayer_name', prayerName);
      HomeWidget.saveWidgetData(
          'widget_prayer_time', DateFormat('hh:mm a').format(next.time));
      _pushWidgetUpdate();
    }
  }

  void _pushWidgetUpdate() {
    HomeWidget.saveWidgetData('widget_inside_mosque', _isInsideMosque);
    HomeWidget.saveWidgetData('widget_mosque_name', _mosqueName ?? '');
    HomeWidget.updateWidget(
        name: 'PrayerWidget',
        androidName: 'PrayerWidget',
        iOSName: 'PrayerWidget');
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: _loadingLocation
            ? const Center(child: CircularProgressIndicator())
            : !_locationGranted
                ? _buildPermissionPrompt(l10n, cs)
                : RefreshIndicator(
                    onRefresh: () async {
                      await _loadPrayerTimes();
                      await _checkMosqueStatus();
                    },
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(child: _buildHeader(l10n, cs)),
                        SliverToBoxAdapter(child: _buildHero(l10n, cs)),
                        SliverToBoxAdapter(child: _buildPrayerList(l10n, cs)),
                        const SliverToBoxAdapter(child: SizedBox(height: 32)),
                      ],
                    ),
                  ),
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────

  Widget _buildHeader(AppLocalizations l10n, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 4, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.appTitle,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                _hijriDateString(),
                style: TextStyle(
                  fontSize: 12,
                  color: cs.onSurface.withValues(alpha: 0.35),
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          const Spacer(),
          IconButton(
            icon: Icon(Icons.explore_outlined,
                color: cs.onSurface.withValues(alpha: 0.5), size: 22),
            tooltip: l10n.qibla,
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        QiblaScreen(initialPosition: _lastPosition))),
          ),
          IconButton(
            icon: Icon(Icons.mosque_outlined,
                color: cs.onSurface.withValues(alpha: 0.5), size: 22),
            tooltip: l10n.mosques,
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        MosquesScreen(controller: widget.controller))),
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined,
                color: cs.onSurface.withValues(alpha: 0.5), size: 22),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        SettingsScreen(controller: widget.controller))),
          ),
        ],
      ),
    );
  }

  // ── Hero ───────────────────────────────────────────────────────────────────

  Widget _buildHero(AppLocalizations l10n, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 36, 20, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Mosque status pill
          GestureDetector(
            onTap: _checkMosqueStatus,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _isInsideMosque
                    ? Colors.green.withValues(alpha: 0.12)
                    : cs.onSurface.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _isInsideMosque
                          ? Colors.greenAccent
                          : cs.onSurface.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _isInsideMosque
                        ? (_mosqueName ?? l10n.insideMosque)
                        : l10n.outsideMosque,
                    style: TextStyle(
                      fontSize: 12,
                      color: _isInsideMosque
                          ? Colors.greenAccent
                          : cs.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 44),

          if (_nextPrayer != null) ...[
            // Label
            Text(
              l10n.nextPrayer.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.5,
                color: cs.onSurface.withValues(alpha: 0.3),
              ),
            ),
            const SizedBox(height: 10),
            // Arabic name — large
            Text(
              _nextPrayer!.arabicName,
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w300,
                color: cs.onSurface,
                height: 1.1,
              ),
            ),
            Text(
              _nextPrayer!.name,
              style: TextStyle(
                fontSize: 14,
                color: cs.onSurface.withValues(alpha: 0.35),
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 16),
            // Time
            Text(
              DateFormat('hh:mm a').format(_nextPrayer!.time),
              style: TextStyle(
                fontSize: 18,
                color: cs.primary,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 28),
            // Countdown
            _buildCountdown(cs),
          ] else ...[
            const SizedBox(height: 40),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }

  Widget _buildCountdown(ColorScheme cs) {
    final h = _timeToNext.inHours;
    final m = _timeToNext.inMinutes % 60;
    final s = _timeToNext.inSeconds % 60;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _countdownUnit(h.toString().padLeft(2, '0'), 'hr', cs),
        _countdownColon(cs),
        _countdownUnit(m.toString().padLeft(2, '0'), 'min', cs),
        _countdownColon(cs),
        _countdownUnit(s.toString().padLeft(2, '0'), 'sec', cs),
      ],
    );
  }

  Widget _countdownUnit(String value, String label, ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 38,
            fontFamily: 'monospace',
            fontWeight: FontWeight.w200,
            color: cs.onSurface,
            height: 1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: cs.onSurface.withValues(alpha: 0.25),
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }

  Widget _countdownColon(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18, left: 6, right: 6),
      child: Text(
        ':',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w200,
          color: cs.onSurface.withValues(alpha: 0.2),
        ),
      ),
    );
  }

  // ── Prayer list ────────────────────────────────────────────────────────────

  Widget _buildPrayerList(AppLocalizations l10n, ColorScheme cs) {
    if (_prayerTimes == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final fmt = DateFormat('hh:mm a');
    final now = DateTime.now();

    return Column(
      children: [
        // Section header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Row(
            children: [
              Text(
                l10n.prayerTimes.toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.5,
                  color: cs.onSurface.withValues(alpha: 0.3),
                ),
              ),
              const Spacer(),
              Text(
                DateFormat('EEE, MMM d').format(_prayerTimes!.date),
                style: TextStyle(
                  fontSize: 11,
                  color: cs.onSurface.withValues(alpha: 0.25),
                ),
              ),
            ],
          ),
        ),
        Divider(
            color: cs.onSurface.withValues(alpha: 0.06),
            height: 1,
            indent: 20,
            endIndent: 20),
        ..._prayerTimes!.prayers.map(
          (p) => _buildPrayerRow(p, fmt, now, cs),
        ),
      ],
    );
  }

  Widget _buildPrayerRow(
      PrayerEntry p, DateFormat fmt, DateTime now, ColorScheme cs) {
    final isNext = _nextPrayer?.name == p.name;
    final isPast = p.time.isBefore(now);
    final isSunrise = p.name == 'Sunrise';

    final nameColor = isPast
        ? cs.onSurface.withValues(alpha: 0.2)
        : isSunrise
            ? cs.onSurface.withValues(alpha: 0.4)
            : isNext
                ? cs.onSurface
                : cs.onSurface.withValues(alpha: 0.7);

    final timeColor = isNext
        ? cs.primary
        : isPast
            ? cs.onSurface.withValues(alpha: 0.2)
            : isSunrise
                ? cs.onSurface.withValues(alpha: 0.4)
                : cs.onSurface.withValues(alpha: 0.55);

    return Container(
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            color: isNext ? cs.primary : Colors.transparent,
            width: 2,
          ),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
          isNext ? 18 : 20, isSunrise ? 10 : 14, 20, isSunrise ? 10 : 14),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Text(
                  p.arabicName,
                  style: TextStyle(
                    fontSize: isSunrise ? 13 : 15,
                    fontWeight:
                        isNext ? FontWeight.w600 : FontWeight.normal,
                    color: nameColor,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  p.name,
                  style: TextStyle(
                    fontSize: 11,
                    color: isPast
                        ? cs.onSurface.withValues(alpha: 0.12)
                        : cs.onSurface.withValues(alpha: 0.25),
                  ),
                ),
              ],
            ),
          ),
          if (isSunrise) ...[
            Icon(Icons.wb_sunny_outlined,
                size: 12,
                color: Colors.amber
                    .withValues(alpha: isPast ? 0.2 : 0.5)),
            const SizedBox(width: 6),
          ],
          Text(
            fmt.format(p.time),
            style: TextStyle(
              fontSize: isSunrise ? 13 : 15,
              fontFamily: 'monospace',
              fontWeight: isNext ? FontWeight.w600 : FontWeight.w300,
              color: timeColor,
            ),
          ),
        ],
      ),
    );
  }

  // ── Permission prompt ──────────────────────────────────────────────────────

  Widget _buildPermissionPrompt(AppLocalizations l10n, ColorScheme cs) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_off_outlined,
                color: cs.onSurface.withValues(alpha: 0.25), size: 56),
            const SizedBox(height: 20),
            Text(
              l10n.locationPermissionRequired,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: cs.onSurface.withValues(alpha: 0.6),
                  fontSize: 15,
                  height: 1.5),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _init,
              child: Text(l10n.grantPermission),
            ),
          ],
        ),
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  String _hijriDateString() {
    final h = HijriCalendar.now();
    return '${h.hDay} ${h.longMonthName} ${h.hYear}';
  }
}
