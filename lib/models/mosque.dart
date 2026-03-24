class Mosque {
  final int? id;
  final String name;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final bool isUserAdded;
  final String? osmId;

  const Mosque({
    this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.radiusMeters = 150.0,
    this.isUserAdded = false,
    this.osmId,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'radius_meters': radiusMeters,
        'is_user_added': isUserAdded ? 1 : 0,
        'osm_id': osmId,
      };

  factory Mosque.fromMap(Map<String, dynamic> map) => Mosque(
        id: map['id'] as int?,
        name: map['name'] as String,
        latitude: map['latitude'] as double,
        longitude: map['longitude'] as double,
        radiusMeters: map['radius_meters'] as double? ?? 150.0,
        isUserAdded: (map['is_user_added'] as int? ?? 0) == 1,
        osmId: map['osm_id'] as String?,
      );

  Mosque copyWith({
    int? id,
    String? name,
    double? latitude,
    double? longitude,
    double? radiusMeters,
    bool? isUserAdded,
    String? osmId,
  }) =>
      Mosque(
        id: id ?? this.id,
        name: name ?? this.name,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        radiusMeters: radiusMeters ?? this.radiusMeters,
        isUserAdded: isUserAdded ?? this.isUserAdded,
        osmId: osmId ?? this.osmId,
      );
}
