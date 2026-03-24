import 'package:flutter_test/flutter_test.dart';
import 'package:mosque_silence/models/mosque.dart';

void main() {
  group('Mosque.toMap / fromMap', () {
    test('roundtrip preserves all fields', () {
      const original = Mosque(
        id: 42,
        name: 'Al-Masjid Al-Haram',
        latitude: 21.4225,
        longitude: 39.8262,
        radiusMeters: 200.0,
        isUserAdded: true,
        osmId: 'way_123456',
      );

      final restored = Mosque.fromMap(original.toMap());

      expect(restored.id, equals(original.id));
      expect(restored.name, equals(original.name));
      expect(restored.latitude, equals(original.latitude));
      expect(restored.longitude, equals(original.longitude));
      expect(restored.radiusMeters, equals(original.radiusMeters));
      expect(restored.isUserAdded, equals(original.isUserAdded));
      expect(restored.osmId, equals(original.osmId));
    });

    test('isUserAdded=true is stored as int 1', () {
      const m = Mosque(name: 'A', latitude: 0, longitude: 0, isUserAdded: true);
      expect(m.toMap()['is_user_added'], equals(1));
    });

    test('isUserAdded=false is stored as int 0', () {
      const m = Mosque(name: 'B', latitude: 0, longitude: 0, isUserAdded: false);
      expect(m.toMap()['is_user_added'], equals(0));
    });

    test('fromMap restores isUserAdded=true from int 1', () {
      final map = {
        'id': 1, 'name': 'Test', 'latitude': 0.0, 'longitude': 0.0,
        'radius_meters': 150.0, 'is_user_added': 1, 'osm_id': null,
      };
      expect(Mosque.fromMap(map).isUserAdded, isTrue);
    });

    test('fromMap defaults radiusMeters to 150 when key is absent', () {
      final map = {
        'id': 1, 'name': 'Test', 'latitude': 24.0, 'longitude': 46.0,
        'is_user_added': 0, 'osm_id': null,
        // no radius_meters key
      };
      expect(Mosque.fromMap(map).radiusMeters, equals(150.0));
    });

    test('null id is omitted from toMap', () {
      const m = Mosque(name: 'A', latitude: 0, longitude: 0);
      expect(m.toMap().containsKey('id'), isFalse);
    });

    test('non-null id is included in toMap', () {
      const m = Mosque(id: 7, name: 'A', latitude: 0, longitude: 0);
      expect(m.toMap()['id'], equals(7));
    });
  });

  group('Mosque.copyWith', () {
    const original = Mosque(
      id: 1,
      name: 'Original',
      latitude: 24.0,
      longitude: 46.0,
      radiusMeters: 100.0,
      isUserAdded: false,
      osmId: 'node_1',
    );

    test('overrides only specified fields', () {
      final copy = original.copyWith(name: 'Updated', radiusMeters: 250.0);
      expect(copy.name, equals('Updated'));
      expect(copy.radiusMeters, equals(250.0));
      // unchanged fields
      expect(copy.id, equals(original.id));
      expect(copy.latitude, equals(original.latitude));
      expect(copy.longitude, equals(original.longitude));
      expect(copy.isUserAdded, equals(original.isUserAdded));
      expect(copy.osmId, equals(original.osmId));
    });

    test('copyWith with no arguments is identical to original', () {
      final copy = original.copyWith();
      expect(copy.name, equals(original.name));
      expect(copy.latitude, equals(original.latitude));
      expect(copy.radiusMeters, equals(original.radiusMeters));
    });

    test('copyWith can flip isUserAdded', () {
      final copy = original.copyWith(isUserAdded: true);
      expect(copy.isUserAdded, isTrue);
    });
  });
}
