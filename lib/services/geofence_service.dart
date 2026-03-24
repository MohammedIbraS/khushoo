import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/mosque.dart';
import 'mosque_service.dart';
import 'ringer_service.dart';
import 'notification_service.dart';

/// Tracks whether the user is inside a mosque and manages ringer state.
/// This service is invoked both from the UI and from the background service.
class GeofenceService {
  static final GeofenceService _instance = GeofenceService._internal();
  factory GeofenceService() => _instance;
  GeofenceService._internal();

  final _mosqueService = MosqueService();
  final _ringerService = RingerService();
  final _notificationService = NotificationService();

  static const _prefKeyInMosque = 'in_mosque';
  static const _prefKeyMosqueName = 'current_mosque_name';

  Mosque? _currentMosque;
  bool _isSilenced = false;

  Mosque? get currentMosque => _currentMosque;
  bool get isInsideMosque => _currentMosque != null;

  /// Called periodically from the background service with fresh GPS position.
  Future<void> onLocationUpdate(Position position) async {
    final mosque = await _mosqueService.getMosqueContaining(
        position.latitude, position.longitude);

    if (mosque != null && _currentMosque == null) {
      // Just entered a mosque — set state first to prevent re-entrancy,
      // but roll back if the side-effects fail.
      _currentMosque = mosque;
      try {
        await _onEnterMosque(mosque);
      } catch (_) {
        _currentMosque = null;
      }
    } else if (mosque == null && _currentMosque != null) {
      // Just left the mosque
      final left = _currentMosque!;
      _currentMosque = null;
      await _onExitMosque(left);
    }
    // Update persistent state so the background service can restore state
    // across process restarts
    await _persistState();
  }

  Future<void> _onEnterMosque(Mosque mosque) async {
    final hasPerm = await _ringerService.hasDndPermission();
    if (hasPerm) {
      await _ringerService.silencePhone();
      _isSilenced = true;
    } else {
      // iOS or no DND permission — send notification prompt
      await _notificationService.showMosqueEnteredNotification(mosque.name);
    }
  }

  Future<void> _onExitMosque(Mosque mosque) async {
    if (_isSilenced) {
      await _ringerService.restoreRinger();
      _isSilenced = false;
      await _notificationService.showMosqueExitedNotification();
    }
  }

  Future<void> _persistState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKeyInMosque, _currentMosque != null);
    await prefs.setString(
        _prefKeyMosqueName, _currentMosque?.name ?? '');
  }

  Future<void> restoreStateFromPrefs() async {
    // On app cold start, restore last known state so we don't re-trigger
    // enter/exit events spuriously.
    final prefs = await SharedPreferences.getInstance();
    final inMosque = prefs.getBool(_prefKeyInMosque) ?? false;
    final name = prefs.getString(_prefKeyMosqueName) ?? '';
    if (inMosque && name.isNotEmpty) {
      _currentMosque = Mosque(
          name: name, latitude: 0, longitude: 0); // placeholder, name matters
      _isSilenced = true;
    }
  }

  // ── Permission helpers ────────────────────────────────────────────────────

  static Future<bool> requestLocationPermission() async {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    return perm == LocationPermission.always ||
        perm == LocationPermission.whileInUse;
  }

  static Future<bool> requestAlwaysOnPermission() async {
    var perm = await Geolocator.checkPermission();
    if (perm != LocationPermission.always) {
      perm = await Geolocator.requestPermission();
    }
    return perm == LocationPermission.always;
  }
}
