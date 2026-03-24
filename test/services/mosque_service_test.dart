import 'package:flutter_test/flutter_test.dart';
import 'package:mosque_silence/services/mosque_service.dart';

void main() {
  group('MosqueService.distanceMeters', () {
    test('distance between the same point is zero', () {
      final d = MosqueService.distanceMeters(24.7136, 46.6753, 24.7136, 46.6753);
      expect(d, closeTo(0.0, 0.001));
    });

    test('distance is symmetric', () {
      final d1 = MosqueService.distanceMeters(24.7136, 46.6753, 21.3891, 39.8579);
      final d2 = MosqueService.distanceMeters(21.3891, 39.8579, 24.7136, 46.6753);
      expect(d1, closeTo(d2, 0.001));
    });

    test('Riyadh to Mecca straight-line is approximately 790 km', () {
      // Riyadh: 24.7136, 46.6753  |  Mecca: 21.3891, 39.8579
      // Straight-line (haversine) distance ≈ 789 km (road distance is ~850 km)
      final d = MosqueService.distanceMeters(24.7136, 46.6753, 21.3891, 39.8579);
      expect(d, closeTo(789000, 10000));
    });

    test('0.001 degree latitude offset is approximately 111 m', () {
      // 1 degree latitude ≈ 111 km, so 0.001 degree ≈ 111 m
      final d = MosqueService.distanceMeters(24.7136, 46.6753, 24.7146, 46.6753);
      expect(d, closeTo(111.0, 5.0));
    });

    test('crossing the equator gives reasonable distance', () {
      // Nairobi (south) to Cairo (north): roughly 3,600 km
      final d = MosqueService.distanceMeters(-1.2921, 36.8219, 30.0444, 31.2357);
      expect(d, closeTo(3600000, 200000));
    });
  });

  group('Mosque containment logic via distanceMeters', () {
    const mosqueLat = 24.7136;
    const mosqueLng = 46.6753;
    const radiusMeters = 150.0;

    test('user at mosque center is inside', () {
      final dist = MosqueService.distanceMeters(
          mosqueLat, mosqueLng, mosqueLat, mosqueLng);
      expect(dist <= radiusMeters, isTrue);
    });

    test('user 100 m away is inside 150 m radius', () {
      // ~0.0009 degrees latitude ≈ 100 m
      final dist = MosqueService.distanceMeters(
          mosqueLat + 0.0009, mosqueLng, mosqueLat, mosqueLng);
      expect(dist, lessThan(radiusMeters));
    });

    test('user 200 m away is outside 150 m radius', () {
      // ~0.0018 degrees latitude ≈ 200 m
      final dist = MosqueService.distanceMeters(
          mosqueLat + 0.0018, mosqueLng, mosqueLat, mosqueLng);
      expect(dist, greaterThan(radiusMeters));
    });

    test('radius boundary is respected regardless of direction', () {
      // Check in four cardinal directions — all should be outside at 200 m
      for (final offset in [
        [0.0018, 0.0],  // north
        [-0.0018, 0.0], // south
        [0.0, 0.0022],  // east (longitude degree is smaller at this lat)
        [0.0, -0.0022], // west
      ]) {
        final dist = MosqueService.distanceMeters(
            mosqueLat + offset[0], mosqueLng + offset[1],
            mosqueLat, mosqueLng);
        expect(dist, greaterThan(radiusMeters),
            reason: 'Expected outside radius in direction $offset');
      }
    });
  });
}
