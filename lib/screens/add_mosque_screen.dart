import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mosque_silence/gen_l10n/app_localizations.dart';
import '../models/mosque.dart';
import '../services/mosque_service.dart';

class AddMosqueScreen extends StatefulWidget {
  final LatLng initialLocation;
  /// When non-null, the screen edits this existing mosque instead of adding.
  final Mosque? existingMosque;

  const AddMosqueScreen({
    super.key,
    required this.initialLocation,
    this.existingMosque,
  });

  @override
  State<AddMosqueScreen> createState() => _AddMosqueScreenState();
}

class _AddMosqueScreenState extends State<AddMosqueScreen> {
  late LatLng _pickedLocation;
  late TextEditingController _nameController;
  late double _radius;
  bool _saving = false;
  final _formKey = GlobalKey<FormState>();

  bool get _isEditing => widget.existingMosque != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final m = widget.existingMosque!;
      _pickedLocation = LatLng(m.latitude, m.longitude);
      _nameController = TextEditingController(text: m.name);
      _radius = m.radiusMeters;
    } else {
      _pickedLocation = widget.initialLocation;
      _nameController = TextEditingController();
      _radius = 150.0;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    if (_isEditing) {
      final updated = widget.existingMosque!.copyWith(
        name: _nameController.text.trim(),
        latitude: _pickedLocation.latitude,
        longitude: _pickedLocation.longitude,
        radiusMeters: _radius,
      );
      await MosqueService().updateMosque(updated);
    } else {
      final mosque = Mosque(
        name: _nameController.text.trim(),
        latitude: _pickedLocation.latitude,
        longitude: _pickedLocation.longitude,
        radiusMeters: _radius,
        isUserAdded: true,
      );
      await MosqueService().addUserMosque(mosque);
    }

    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
          title: Text(_isEditing ? l10n.editPrayerPlace : l10n.addPrayerPlace)),
      body: Column(
        children: [
          SizedBox(
            height: 300,
            child: Stack(
              children: [
                FlutterMap(
                  options: MapOptions(
                    initialCenter: _pickedLocation,
                    initialZoom: 16,
                    onTap: (_, latlng) =>
                        setState(() => _pickedLocation = latlng),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName:
                          'com.mosquesilence.mosque_silence',
                    ),
                    CircleLayer(circles: [
                      CircleMarker(
                        point: _pickedLocation,
                        radius: _radius,
                        color: cs.primary.withValues(alpha: 0.2),
                        borderColor: cs.primary,
                        borderStrokeWidth: 2,
                        useRadiusInMeter: true,
                      ),
                    ]),
                    MarkerLayer(markers: [
                      Marker(
                        point: _pickedLocation,
                        width: 40,
                        height: 40,
                        child: Icon(Icons.location_pin,
                            color: cs.primary, size: 40),
                      ),
                    ]),
                  ],
                ),
                Positioned(
                  bottom: 8,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        l10n.tapMapToPlacePin,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      style: TextStyle(color: cs.onSurface),
                      decoration: InputDecoration(
                        labelText: l10n.mosquePlaceName,
                        labelStyle: TextStyle(
                            color: cs.onSurface.withValues(alpha: 0.6)),
                        filled: true,
                        fillColor: cs.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty)
                              ? l10n.pleaseEnterName
                              : null,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.geofenceRadius(_radius.toInt()),
                      style: TextStyle(
                          color: cs.onSurface.withValues(alpha: 0.7),
                          fontSize: 14),
                    ),
                    Slider(
                      value: _radius,
                      min: 50,
                      max: 500,
                      divisions: 18,
                      label: '${_radius.toInt()} m',
                      onChanged: (v) => setState(() => _radius = v),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${_pickedLocation.latitude.toStringAsFixed(5)}, '
                      '${_pickedLocation.longitude.toStringAsFixed(5)}',
                      style: TextStyle(
                          color: cs.onSurface.withValues(alpha: 0.4),
                          fontSize: 12),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: cs.primary,
                          foregroundColor: Colors.white,
                          padding:
                              const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : Text(
                                _isEditing ? l10n.save : l10n.savePlace,
                                style: const TextStyle(fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
