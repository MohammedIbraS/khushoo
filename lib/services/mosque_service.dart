import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import '../models/mosque.dart';
import 'database_service.dart';

class MosqueService {
  static final MosqueService _instance = MosqueService._internal();
  factory MosqueService() => _instance;
  MosqueService._internal();

  final _db = DatabaseService();

  static const _overpassUrl = 'https://overpass-api.de/api/interpreter';
  static const _syncIntervalDays = 7;
  // Fetch mosques within 2km of the user's position
  static const _fetchRadiusMeters = 2000;
  // Re-sync when user has moved more than 5km from last sync point
  static const _resyncThresholdKm = 5.0;

  Future<List<Mosque>> getMosques() async {
    return _db.getAllMosques();
  }

  Future<List<Mosque>> getNearbyMosques(
      double lat, double lng, double radiusKm) async {
    final all = await _db.getAllMosques();
    return all
        .where((m) => _haversineKm(lat, lng, m.latitude, m.longitude) <= radiusKm)
        .toList()
      ..sort((a, b) {
        final da = _haversineKm(lat, lng, a.latitude, a.longitude);
        final db2 = _haversineKm(lat, lng, b.latitude, b.longitude);
        return da.compareTo(db2);
      });
  }

  /// Returns the mosque the user is currently inside, or null.
  Future<Mosque?> getMosqueContaining(double lat, double lng) async {
    await _syncIfNeeded(lat, lng);
    final nearby = await getNearbyMosques(lat, lng, 0.5);
    for (final m in nearby) {
      final distMeters =
          _haversineKm(lat, lng, m.latitude, m.longitude) * 1000;
      if (distMeters <= m.radiusMeters) return m;
    }
    return null;
  }

  Future<int> addUserMosque(Mosque mosque) async {
    return _db.insertMosque(mosque.copyWith(isUserAdded: true));
  }

  Future<void> deleteUserMosque(int id) async {
    await _db.deleteMosque(id);
  }

  Future<void> updateMosque(Mosque mosque) async {
    await _db.updateMosque(mosque);
  }

  // ── OSM Sync ──────────────────────────────────────────────────────────────

  Future<void> _syncIfNeeded(double lat, double lng) async {
    final lastSync = await _db.getMetadata('osm_last_sync');
    final lastLat = await _db.getMetadata('osm_last_sync_lat');
    final lastLng = await _db.getMetadata('osm_last_sync_lng');

    if (lastSync != null && lastLat != null && lastLng != null) {
      final last = DateTime.tryParse(lastSync);
      final syncLat = double.tryParse(lastLat);
      final syncLng = double.tryParse(lastLng);

      if (last != null && syncLat != null && syncLng != null) {
        final fresh =
            DateTime.now().difference(last).inDays < _syncIntervalDays;
        final close =
            _haversineKm(lat, lng, syncLat, syncLng) < _resyncThresholdKm;
        if (fresh && close) return;
      }
    }

    await fetchAndCacheFromOsm(lat, lng);
  }

  Future<bool> fetchAndCacheFromOsm(double lat, double lng) async {
    try {
      final query = '''
[out:json][timeout:30];
(
  node["amenity"="place_of_worship"]["religion"="muslim"](around:$_fetchRadiusMeters,$lat,$lng);
  way["amenity"="place_of_worship"]["religion"="muslim"](around:$_fetchRadiusMeters,$lat,$lng);
);
out center;
''';

      final response = await http
          .post(Uri.parse(_overpassUrl), body: {'data': query})
          .timeout(const Duration(seconds: 40));

      if (response.statusCode != 200) return false;

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final elements = json['elements'] as List<dynamic>;

      final mosques = <Mosque>[];
      for (final el in elements) {
        final tags = (el['tags'] as Map<String, dynamic>?) ?? {};
        final name = (tags['name'] as String?) ??
            (tags['name:ar'] as String?) ??
            (tags['name:en'] as String?) ??
            'Mosque';

        double? elLat, elLng;
        if (el['type'] == 'node') {
          elLat = (el['lat'] as num).toDouble();
          elLng = (el['lon'] as num).toDouble();
        } else if (el['type'] == 'way') {
          final center = el['center'] as Map<String, dynamic>?;
          if (center != null) {
            elLat = (center['lat'] as num).toDouble();
            elLng = (center['lon'] as num).toDouble();
          }
        }

        if (elLat != null && elLng != null) {
          mosques.add(Mosque(
            name: name,
            latitude: elLat,
            longitude: elLng,
            osmId: '${el['type']}_${el['id']}',
          ));
        }
      }

      await _db.insertMosques(mosques);
      await _db.setMetadata('osm_last_sync', DateTime.now().toIso8601String());
      await _db.setMetadata('osm_last_sync_lat', lat.toString());
      await _db.setMetadata('osm_last_sync_lng', lng.toString());
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Haversine distance (km) ───────────────────────────────────────────────

  static double _haversineKm(
      double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = _rad(lat2 - lat1);
    final dLon = _rad(lon2 - lon1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(lat1)) *
            math.cos(_rad(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    return r * 2 * math.asin(math.sqrt(a));
  }

  static double _rad(double deg) => deg * math.pi / 180.0;

  static double distanceMeters(
          double lat1, double lon1, double lat2, double lon2) =>
      _haversineKm(lat1, lon1, lat2, lon2) * 1000;
}
