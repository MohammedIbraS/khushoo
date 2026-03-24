# خشوع · Khushoo

A Flutter app that automatically silences your phone when you enter a mosque and delivers Adhan & Iqama notifications at prayer times.

---

## Features

- **Auto-silence** — detects mosque entry via GPS geofencing and enables Do Not Disturb automatically, restores ringer on exit
- **Prayer times** — accurate Adhan and Iqama notifications using multiple calculation methods (Umm Al-Qura, Karachi, Egyptian, and more)
- **Qibla compass** — points toward Mecca using the device magnetometer
- **Home screen widget** — shows the next prayer, countdown, and current mosque status
- **Global mosque data** — fetches mosque locations from OpenStreetMap for any city worldwide
- **Arabic & English** — full localisation in both languages

## Screenshots

_Coming soon_

## Requirements

- Android 8.0+ (API 26)
- Location permission set to **"Allow all the time"**
- Do Not Disturb access granted
- Battery optimisation disabled for the app

## Privacy

All location data is processed entirely on-device. Nothing is transmitted to any server except an anonymous area query to the [OpenStreetMap Overpass API](https://overpass-api.de) to fetch nearby mosque locations.

Full privacy policy: [mohammedibras.github.io/khushoo/privacy_policy.html](https://mohammedibras.github.io/khushoo/privacy_policy.html)

## Tech Stack

| Layer | Library |
|---|---|
| Prayer times | [adhan](https://pub.dev/packages/adhan) |
| Background service | [flutter_background_service](https://pub.dev/packages/flutter_background_service) |
| Notifications | [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications) |
| Location | [geolocator](https://pub.dev/packages/geolocator) |
| Map | [flutter_map](https://pub.dev/packages/flutter_map) + OpenStreetMap tiles |
| Compass | [flutter_compass](https://pub.dev/packages/flutter_compass) |
| Home widget | [home_widget](https://pub.dev/packages/home_widget) |
| Local DB | [sqflite](https://pub.dev/packages/sqflite) |

## Building

```bash
# Install dependencies
flutter pub get

# Run tests
flutter test

# Debug build
flutter run

# Release AAB (for Play Store)
flutter build appbundle --release
```

> **Note:** Release builds require `android/key.properties` with your keystore credentials. See `android/app/build.gradle` for the expected format. Never commit `key.properties` or your `.jks` file.

## Project Structure

```
lib/
├── background/        # Background service (geofencing loop, notification scheduling)
├── models/            # Mosque, PrayerTimesModel
├── screens/           # Home, Qibla, Mosques, Settings, Onboarding
└── services/          # GeofenceService, MosqueService, PrayerService,
                       # NotificationService, RingerService, SettingsService
android/
└── app/src/main/
    ├── kotlin/        # PrayerWidget.kt (home screen widget)
    └── res/           # Widget layout, icons, styles
test/
├── models/            # Mosque and PrayerTimesModel unit tests
└── services/          # MosqueService and PrayerService unit tests
```

## License

MIT
