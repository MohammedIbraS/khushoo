import 'package:adhan/adhan.dart';
import '../models/prayer_times_model.dart';

class PrayerService {
  static final PrayerService _instance = PrayerService._internal();
  factory PrayerService() => _instance;
  PrayerService._internal();

  static CalculationParameters _paramsForMethod(String? methodKey) {
    switch (methodKey) {
      case 'karachi':
        return CalculationMethod.karachi.getParameters();
      case 'north_america':
        return CalculationMethod.north_america.getParameters();
      case 'egyptian':
        return CalculationMethod.egyptian.getParameters();
      case 'muslim_world_league':
        return CalculationMethod.muslim_world_league.getParameters();
      case 'kuwait':
        return CalculationMethod.kuwait.getParameters();
      case 'umm_al_qura':
      default:
        return CalculationMethod.umm_al_qura.getParameters();
    }
  }

  /// Calculate today's prayer times for the given coordinates.
  PrayerTimesModel calculate({
    required double latitude,
    required double longitude,
    DateTime? date,
    String? methodKey,
  }) {
    final target = date ?? DateTime.now();
    final coords = Coordinates(latitude, longitude);
    final params = _paramsForMethod(methodKey);
    final components = DateComponents(target.year, target.month, target.day);
    final pt = PrayerTimes(coords, components, params);

    return PrayerTimesModel(
      fajr: pt.fajr,
      sunrise: pt.sunrise,
      dhuhr: pt.dhuhr,
      asr: pt.asr,
      maghrib: pt.maghrib,
      isha: pt.isha,
      date: target,
    );
  }

  /// Prayer times for the next N days (used for bulk notification scheduling).
  List<PrayerTimesModel> calculateRange({
    required double latitude,
    required double longitude,
    int days = 3,
    String? methodKey,
  }) {
    final results = <PrayerTimesModel>[];
    for (int i = 0; i < days; i++) {
      results.add(calculate(
        latitude: latitude,
        longitude: longitude,
        date: DateTime.now().add(Duration(days: i)),
        methodKey: methodKey,
      ));
    }
    return results;
  }
}
