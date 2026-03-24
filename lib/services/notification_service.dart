import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../models/prayer_times_model.dart';

class NotificationService {
  static final NotificationService _instance =
      NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final _plugin = FlutterLocalNotificationsPlugin();

  // Notification channel IDs
  static const _adhanSoundChannelId = 'adhan_sound';
  static const _adhanSilentChannelId = 'adhan_silent';
  static const _iqamaChannelId = 'iqama_channel';
  static const _mosqueChannelId = 'mosque_channel';

  Future<void> init() async {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Riyadh'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    // mosque_bg MUST be created first — the background service foreground
    // notification posts to this channel immediately on startup (Android 14+).
    await _createChannel(
      'mosque_bg',
      'Background Service',
      'Keeps location monitoring running in the background',
      importance: Importance.low,
    );
    await _createChannel(
      _iqamaChannelId,
      'Iqama',
      'Notifications for iqama (prayer start)',
      importance: Importance.high,
    );
    await _createChannel(
      _mosqueChannelId,
      'Mosque',
      'Notifications when entering or leaving a mosque',
      importance: Importance.defaultImportance,
    );
    // Adhan channel WITHOUT custom sound
    await _createChannel(
      _adhanSilentChannelId,
      'Adhan',
      'Prayer call notifications',
      importance: Importance.high,
    );
    // Adhan channel WITH custom sound — created last, safe to fail if
    // adhan.mp3 is not yet placed in android/app/src/main/res/raw/
    try {
      await _createAdhanSoundChannel();
    } catch (_) {
      // adhan.mp3 not found — fall back to default sound channel
    }
  }

  Future<void> _createAdhanSoundChannel() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(const AndroidNotificationChannel(
          _adhanSoundChannelId,
          'Adhan',
          description: 'Prayer call notifications with adhan sound',
          importance: Importance.high,
          sound: RawResourceAndroidNotificationSound('adhan'),
          playSound: true,
        ));
  }

  Future<void> _createChannel(
    String id,
    String name,
    String description, {
    Importance importance = Importance.defaultImportance,
  }) async {
    final channel = AndroidNotificationChannel(
      id,
      name,
      description: description,
      importance: importance,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  // ── Prayer Notifications ──────────────────────────────────────────────────

  Future<void> schedulePrayerNotifications(
    List<PrayerTimesModel> prayerDays, {
    required Map<String, int> iqamaOffsets,
    required Map<String, bool> adhanEnabled,
    required Map<String, bool> iqamaEnabled,
    bool adhanSoundEnabled = true,
  }) async {
    await cancelAllPrayerNotifications();

    int id = 100;
    final now = DateTime.now();
    final adhanChannelId =
        adhanSoundEnabled ? _adhanSoundChannelId : _adhanSilentChannelId;

    for (final day in prayerDays) {
      for (final prayer in day.adhanPrayers) {
        if (prayer.time.isBefore(now)) continue;

        // Adhan notification
        if (adhanEnabled[prayer.name] ?? true) {
          await _scheduleNotification(
            id: id++,
            title: '${prayer.arabicName}  •  ${prayer.name}',
            body: 'It is time for ${prayer.name} prayer.',
            scheduledTime: prayer.time,
            channelId: adhanChannelId,
            useCustomSound: adhanSoundEnabled,
          );
        }

        // Iqama notification
        final offsetMin = iqamaOffsets[prayer.name] ?? 15;
        if ((iqamaEnabled[prayer.name] ?? true) && offsetMin > 0) {
          final iqamaTime =
              prayer.time.add(Duration(minutes: offsetMin));
          if (iqamaTime.isAfter(now)) {
            await _scheduleNotification(
              id: id++,
              title: 'Iqama — ${prayer.name}',
              body: 'Prayer is starting now.',
              scheduledTime: iqamaTime,
              channelId: _iqamaChannelId,
            );
          }
        }
      }
    }
  }

  Future<void> cancelAllPrayerNotifications() async {
    await _plugin.cancelAll();
  }

  // ── Mosque Notifications ──────────────────────────────────────────────────

  Future<void> showMosqueEnteredNotification(String mosqueName) async {
    await _plugin.show(
      1,
      'You\'re in a mosque',
      'Please silence your phone — you are inside $mosqueName.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _mosqueChannelId,
          'Mosque',
          channelDescription: 'Mosque entry/exit notifications',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> showMosqueExitedNotification() async {
    await _plugin.show(
      2,
      'Left mosque',
      'Ringer restored.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _mosqueChannelId,
          'Mosque',
          channelDescription: 'Mosque entry/exit notifications',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    required String channelId,
    bool useCustomSound = false,
  }) async {
    final tzTime = tz.TZDateTime.from(scheduledTime, tz.local);

    final AndroidNotificationDetails androidDetails;
    if (useCustomSound) {
      androidDetails = AndroidNotificationDetails(
        channelId,
        'Adhan',
        channelDescription: 'Prayer call notifications',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        sound: const RawResourceAndroidNotificationSound('adhan'),
        playSound: true,
      );
    } else {
      androidDetails = AndroidNotificationDetails(
        channelId,
        channelId == _adhanSoundChannelId || channelId == _adhanSilentChannelId
            ? 'Adhan'
            : 'Iqama',
        channelDescription: '',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      );
    }

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tzTime,
      NotificationDetails(
        android: androidDetails,
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<bool> requestPermissions() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? false;
  }
}
