import 'package:flutter_test/flutter_test.dart';
import 'package:mosque_silence/models/prayer_times_model.dart';

// Builds a model relative to a reference "now" so tests aren't time-dependent.
PrayerTimesModel _makeModel({
  required DateTime now,
  int fajrHoursAgo = 8,
  int sunriseHoursAgo = 7,
  int dhuhrHoursAgo = 4,
  int asrHoursFromNow = 1,
  int maghribHoursFromNow = 3,
  int ishaHoursFromNow = 5,
}) {
  return PrayerTimesModel(
    fajr: now.subtract(Duration(hours: fajrHoursAgo)),
    sunrise: now.subtract(Duration(hours: sunriseHoursAgo)),
    dhuhr: now.subtract(Duration(hours: dhuhrHoursAgo)),
    asr: now.add(Duration(hours: asrHoursFromNow)),
    maghrib: now.add(Duration(hours: maghribHoursFromNow)),
    isha: now.add(Duration(hours: ishaHoursFromNow)),
    date: now,
  );
}

void main() {
  group('PrayerTimesModel.nextPrayer', () {
    test('returns the first upcoming prayer', () {
      final now = DateTime.now();
      final model = _makeModel(now: now);
      // fajr, sunrise, dhuhr are past; asr is next
      expect(model.nextPrayer()?.name, equals('Asr'));
    });

    test('returns fajr when all prayers are in the future', () {
      final now = DateTime.now();
      final model = PrayerTimesModel(
        fajr: now.add(const Duration(hours: 1)),
        sunrise: now.add(const Duration(hours: 2)),
        dhuhr: now.add(const Duration(hours: 4)),
        asr: now.add(const Duration(hours: 6)),
        maghrib: now.add(const Duration(hours: 8)),
        isha: now.add(const Duration(hours: 9)),
        date: now,
      );
      expect(model.nextPrayer()?.name, equals('Fajr'));
    });

    test('returns null when all prayers have passed', () {
      final now = DateTime.now();
      final model = PrayerTimesModel(
        fajr: now.subtract(const Duration(hours: 10)),
        sunrise: now.subtract(const Duration(hours: 9)),
        dhuhr: now.subtract(const Duration(hours: 6)),
        asr: now.subtract(const Duration(hours: 4)),
        maghrib: now.subtract(const Duration(hours: 2)),
        isha: now.subtract(const Duration(hours: 1)),
        date: now,
      );
      expect(model.nextPrayer(), isNull);
    });

    test('sunrise is not considered an adhan prayer', () {
      final now = DateTime.now();
      // Only sunrise is upcoming — nextPrayer should skip it and return null
      final model = PrayerTimesModel(
        fajr: now.subtract(const Duration(hours: 2)),
        sunrise: now.add(const Duration(hours: 1)), // upcoming but not adhan
        dhuhr: now.subtract(const Duration(hours: 1)),
        asr: now.subtract(const Duration(minutes: 30)),
        maghrib: now.subtract(const Duration(minutes: 10)),
        isha: now.subtract(const Duration(minutes: 5)),
        date: now,
      );
      expect(model.nextPrayer(), isNull);
    });
  });

  group('PrayerTimesModel.currentOrLastPrayer', () {
    test('returns the most recent past prayer', () {
      final now = DateTime.now();
      final model = _makeModel(now: now);
      // fajr, sunrise, dhuhr are past; dhuhr is last adhan prayer before now
      expect(model.currentOrLastPrayer()?.name, equals('Dhuhr'));
    });

    test('returns null when no prayer has occurred yet today', () {
      final now = DateTime.now();
      final model = PrayerTimesModel(
        fajr: now.add(const Duration(hours: 1)),
        sunrise: now.add(const Duration(hours: 2)),
        dhuhr: now.add(const Duration(hours: 4)),
        asr: now.add(const Duration(hours: 6)),
        maghrib: now.add(const Duration(hours: 8)),
        isha: now.add(const Duration(hours: 9)),
        date: now,
      );
      expect(model.currentOrLastPrayer(), isNull);
    });

    test('returns isha when it is the last prayer of the day', () {
      final now = DateTime.now();
      final model = PrayerTimesModel(
        fajr: now.subtract(const Duration(hours: 10)),
        sunrise: now.subtract(const Duration(hours: 9)),
        dhuhr: now.subtract(const Duration(hours: 6)),
        asr: now.subtract(const Duration(hours: 4)),
        maghrib: now.subtract(const Duration(hours: 2)),
        isha: now.subtract(const Duration(hours: 1)),
        date: now,
      );
      expect(model.currentOrLastPrayer()?.name, equals('Isha'));
    });

    test('sunrise is excluded from currentOrLastPrayer', () {
      final now = DateTime.now();
      // Only fajr and sunrise are past — should return fajr, not sunrise
      final model = PrayerTimesModel(
        fajr: now.subtract(const Duration(hours: 2)),
        sunrise: now.subtract(const Duration(hours: 1)),
        dhuhr: now.add(const Duration(hours: 2)),
        asr: now.add(const Duration(hours: 4)),
        maghrib: now.add(const Duration(hours: 6)),
        isha: now.add(const Duration(hours: 7)),
        date: now,
      );
      expect(model.currentOrLastPrayer()?.name, equals('Fajr'));
    });
  });

  group('PrayerEntry.arabicName', () {
    final t = DateTime.utc(2024);

    test('Fajr → الفجر', () =>
        expect(PrayerEntry('Fajr', t).arabicName, equals('الفجر')));
    test('Sunrise → الشروق', () =>
        expect(PrayerEntry('Sunrise', t).arabicName, equals('الشروق')));
    test('Dhuhr → الظهر', () =>
        expect(PrayerEntry('Dhuhr', t).arabicName, equals('الظهر')));
    test('Asr → العصر', () =>
        expect(PrayerEntry('Asr', t).arabicName, equals('العصر')));
    test('Maghrib → المغرب', () =>
        expect(PrayerEntry('Maghrib', t).arabicName, equals('المغرب')));
    test('Isha → العشاء', () =>
        expect(PrayerEntry('Isha', t).arabicName, equals('العشاء')));
    test('unknown name is returned as-is', () =>
        expect(PrayerEntry('Unknown', t).arabicName, equals('Unknown')));
  });

  group('PrayerTimesModel prayer lists', () {
    final now = DateTime.now();
    final model = PrayerTimesModel(
      fajr: now, sunrise: now, dhuhr: now,
      asr: now, maghrib: now, isha: now, date: now,
    );

    test('prayers list contains 6 entries including sunrise', () {
      expect(model.prayers.length, equals(6));
      expect(model.prayers.any((p) => p.name == 'Sunrise'), isTrue);
    });

    test('adhanPrayers contains 5 entries and excludes sunrise', () {
      expect(model.adhanPrayers.length, equals(5));
      expect(model.adhanPrayers.any((p) => p.name == 'Sunrise'), isFalse);
    });

    test('adhanPrayers contains all five adhan prayers', () {
      final names = model.adhanPrayers.map((p) => p.name).toSet();
      expect(names, containsAll(['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']));
    });
  });
}
