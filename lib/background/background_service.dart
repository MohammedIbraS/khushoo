import 'dart:async';
import 'dart:ui';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import '../services/geofence_service.dart';
import '../services/prayer_service.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';

/// Initializes and configures the background service.
Future<void> initBackgroundService() async {
  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onBackgroundStart,
      isForegroundMode: true,
      autoStart: true,
      autoStartOnBoot: true,
      notificationChannelId: 'mosque_bg',
      initialNotificationTitle: 'Mosque Silence',
      initialNotificationContent: 'Monitoring location...',
      foregroundServiceNotificationId: 10,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: true,
      onForeground: onBackgroundStart,
      onBackground: onIosBackground,
    ),
  );
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  return true;
}

@pragma('vm:entry-point')
void onBackgroundStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  await NotificationService().init();
  await GeofenceService().restoreStateFromPrefs();

  final locationTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
    await _checkLocation();
  });

  await _schedulePrayerNotifications();
  final prayerTimer = Timer.periodic(const Duration(hours: 24), (_) async {
    await _schedulePrayerNotifications();
  });

  service.on('stop').listen((_) {
    locationTimer.cancel();
    prayerTimer.cancel();
    service.stopSelf();
  });
}

Future<void> _checkLocation() async {
  try {
    final perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      return;
    }

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 10),
    );
    await GeofenceService().onLocationUpdate(position);
  } catch (_) {
    // GPS unavailable, skip
  }
}

Future<void> _schedulePrayerNotifications() async {
  try {
    final perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      return;
    }

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.medium,
      timeLimit: const Duration(seconds: 15),
    );

    final settings = SettingsService();
    final methodKey = await settings.getCalculationMethod();
    final adhanSound = await settings.getAdhanSoundEnabled();
    final prayerDays = PrayerService().calculateRange(
      latitude: position.latitude,
      longitude: position.longitude,
      days: 3,
      methodKey: methodKey,
    );

    await NotificationService().schedulePrayerNotifications(
      prayerDays,
      iqamaOffsets: await settings.getIqamaOffsets(),
      adhanEnabled: await settings.getAdhanEnabled(),
      iqamaEnabled: await settings.getIqamaEnabled(),
      adhanSoundEnabled: adhanSound,
    );

  } catch (_) {
    // ignore
  }
}
