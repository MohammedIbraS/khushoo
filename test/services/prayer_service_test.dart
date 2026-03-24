import 'package:flutter_test/flutter_test.dart';
import 'package:mosque_silence/services/prayer_service.dart';

void main() {
  final service = PrayerService();

  // Fixed date so tests don't depend on when they're run
  final testDate = DateTime(2024, 6, 15);

  group('PrayerService.calculate', () {
    test('returns times for all six prayers', () {
      final pt = service.calculate(
        latitude: 24.7136,
        longitude: 46.6753,
        date: testDate,
      );
      expect(pt.fajr, isNotNull);
      expect(pt.sunrise, isNotNull);
      expect(pt.dhuhr, isNotNull);
      expect(pt.asr, isNotNull);
      expect(pt.maghrib, isNotNull);
      expect(pt.isha, isNotNull);
    });

    test('prayer times are in strict chronological order', () {
      final pt = service.calculate(
        latitude: 24.7136,
        longitude: 46.6753,
        date: testDate,
      );
      expect(pt.fajr.isBefore(pt.sunrise), isTrue);
      expect(pt.sunrise.isBefore(pt.dhuhr), isTrue);
      expect(pt.dhuhr.isBefore(pt.asr), isTrue);
      expect(pt.asr.isBefore(pt.maghrib), isTrue);
      expect(pt.maghrib.isBefore(pt.isha), isTrue);
    });

    test('date field on returned model matches the requested date', () {
      final pt = service.calculate(
        latitude: 24.7136,
        longitude: 46.6753,
        date: testDate,
      );
      expect(pt.date.year, equals(testDate.year));
      expect(pt.date.month, equals(testDate.month));
      expect(pt.date.day, equals(testDate.day));
    });

    test('different calculation methods produce different fajr times', () {
      final umm = service.calculate(
        latitude: 24.7136,
        longitude: 46.6753,
        date: testDate,
        methodKey: 'umm_al_qura',
      );
      final karachi = service.calculate(
        latitude: 24.7136,
        longitude: 46.6753,
        date: testDate,
        methodKey: 'karachi',
      );
      expect(umm.fajr, isNot(equals(karachi.fajr)));
    });

    test('unknown method key falls back to umm_al_qura', () {
      final fallback = service.calculate(
        latitude: 24.7136,
        longitude: 46.6753,
        date: testDate,
        methodKey: 'nonexistent_method',
      );
      final explicit = service.calculate(
        latitude: 24.7136,
        longitude: 46.6753,
        date: testDate,
        methodKey: 'umm_al_qura',
      );
      expect(fallback.fajr, equals(explicit.fajr));
    });

    test('London prayer times differ from Riyadh', () {
      final riyadh = service.calculate(
          latitude: 24.7136, longitude: 46.6753, date: testDate);
      final london = service.calculate(
          latitude: 51.5074, longitude: -0.1278, date: testDate);
      expect(riyadh.fajr, isNot(equals(london.fajr)));
    });
  });

  group('PrayerService.calculateRange', () {
    test('returns the requested number of days', () {
      final range = service.calculateRange(
          latitude: 24.7136, longitude: 46.6753, days: 3);
      expect(range.length, equals(3));
    });

    test('each day in the range is one day apart', () {
      final range = service.calculateRange(
          latitude: 24.7136, longitude: 46.6753, days: 5);
      for (int i = 1; i < range.length; i++) {
        final diff = range[i].date.difference(range[i - 1].date).inDays;
        expect(diff, equals(1));
      }
    });

    test('first day in range is today', () {
      final range = service.calculateRange(
          latitude: 24.7136, longitude: 46.6753, days: 2);
      final today = DateTime.now();
      expect(range.first.date.year, equals(today.year));
      expect(range.first.date.month, equals(today.month));
      expect(range.first.date.day, equals(today.day));
    });

    test('each day has prayer times in chronological order', () {
      final range = service.calculateRange(
          latitude: 24.7136, longitude: 46.6753, days: 3);
      for (final pt in range) {
        expect(pt.fajr.isBefore(pt.sunrise), isTrue);
        expect(pt.maghrib.isBefore(pt.isha), isTrue);
      }
    });
  });
}
