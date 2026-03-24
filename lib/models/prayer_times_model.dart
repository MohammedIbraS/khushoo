class PrayerTimesModel {
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;
  final DateTime date;

  const PrayerTimesModel({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.date,
  });

  List<PrayerEntry> get prayers => [
        PrayerEntry('Fajr', fajr),
        PrayerEntry('Sunrise', sunrise),
        PrayerEntry('Dhuhr', dhuhr),
        PrayerEntry('Asr', asr),
        PrayerEntry('Maghrib', maghrib),
        PrayerEntry('Isha', isha),
      ];

  List<PrayerEntry> get adhanPrayers => [
        PrayerEntry('Fajr', fajr),
        PrayerEntry('Dhuhr', dhuhr),
        PrayerEntry('Asr', asr),
        PrayerEntry('Maghrib', maghrib),
        PrayerEntry('Isha', isha),
      ];

  PrayerEntry? nextPrayer() {
    final now = DateTime.now();
    for (final p in adhanPrayers) {
      if (p.time.isAfter(now)) return p;
    }
    return null;
  }

  PrayerEntry? currentOrLastPrayer() {
    final now = DateTime.now();
    PrayerEntry? last;
    for (final p in adhanPrayers) {
      if (p.time.isBefore(now)) last = p;
    }
    return last;
  }
}

class PrayerEntry {
  final String name;
  final DateTime time;

  const PrayerEntry(this.name, this.time);

  // Arabic names
  String get arabicName {
    switch (name) {
      case 'Fajr':
        return 'الفجر';
      case 'Sunrise':
        return 'الشروق';
      case 'Dhuhr':
        return 'الظهر';
      case 'Asr':
        return 'العصر';
      case 'Maghrib':
        return 'المغرب';
      case 'Isha':
        return 'العشاء';
      default:
        return name;
    }
  }
}
