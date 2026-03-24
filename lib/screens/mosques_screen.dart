import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:mosque_silence/gen_l10n/app_localizations.dart';
import '../app_controller.dart';
import '../models/mosque.dart';
import '../services/mosque_service.dart';
import 'add_mosque_screen.dart';

class MosquesScreen extends StatefulWidget {
  final AppController controller;
  const MosquesScreen({super.key, required this.controller});

  @override
  State<MosquesScreen> createState() => _MosquesScreenState();
}

class _MosquesScreenState extends State<MosquesScreen>
    with SingleTickerProviderStateMixin {
  final _mosqueService = MosqueService();
  final _mapController = MapController();

  List<Mosque> _nearby = [];
  LatLng _userLocation = const LatLng(24.7136, 46.6753);
  bool _loading = true;
  bool _syncing = false;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 15),
      );
      _userLocation = LatLng(pos.latitude, pos.longitude);
    } catch (_) {}

    final nearby = await _mosqueService.getNearbyMosques(
        _userLocation.latitude, _userLocation.longitude, 5.0);
    if (mounted) {
      setState(() {
        _nearby = nearby;
        _loading = false;
      });
    }
  }

  Future<void> _syncOsm() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _syncing = true);
    final ok = await _mosqueService.fetchAndCacheFromOsm(
        _userLocation.latitude, _userLocation.longitude);
    await _load();
    setState(() => _syncing = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? l10n.mosqueDataUpdated : l10n.mosqueDataUpdateFailed),
      ));
    }
  }

  Future<void> _editMosque(Mosque mosque) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
          builder: (_) => AddMosqueScreen(
                initialLocation: LatLng(mosque.latitude, mosque.longitude),
                existingMosque: mosque,
              )),
    );
    if (result == true) await _load();
  }

  Future<void> _navigateAddMosque() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
          builder: (_) => AddMosqueScreen(initialLocation: _userLocation)),
    );
    if (result == true) await _load();
  }

  Future<void> _deleteMosque(Mosque mosque) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.removeMosque),
        content: Text(l10n.removeMosqueConfirm(mosque.name)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel)),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.remove,
                  style: const TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true && mosque.id != null) {
      await _mosqueService.deleteUserMosque(mosque.id!);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.mosques),
        actions: [
          if (_syncing)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            IconButton(
              icon: const Icon(Icons.sync),
              tooltip: l10n.refreshMosqueData,
              onPressed: _syncOsm,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: l10n.map),
            Tab(text: l10n.list),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: cs.primary,
        onPressed: _navigateAddMosque,
        icon: const Icon(Icons.add_location_alt),
        label: Text(l10n.addPlace),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildMap(cs),
                _buildList(l10n, cs),
              ],
            ),
    );
  }

  Widget _buildMap(ColorScheme cs) {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(initialCenter: _userLocation, initialZoom: 13),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.mosquesilence.mosque_silence',
        ),
        CircleLayer(
          circles: _nearby
              .map((m) => CircleMarker(
                    point: LatLng(m.latitude, m.longitude),
                    radius: m.radiusMeters,
                    color: (m.isUserAdded ? Colors.orange : cs.primary)
                        .withValues(alpha: 0.2),
                    borderColor: m.isUserAdded ? Colors.orange : cs.primary,
                    borderStrokeWidth: 1.5,
                    useRadiusInMeter: true,
                  ))
              .toList(),
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: _userLocation,
              width: 24,
              height: 24,
              child: Container(
                decoration: BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2)),
              ),
            ),
            ..._nearby.map((m) => Marker(
                  point: LatLng(m.latitude, m.longitude),
                  width: 36,
                  height: 36,
                  child: GestureDetector(
                    onTap: () => _showMosqueInfo(m),
                    child: Icon(
                      Icons.mosque,
                      color: m.isUserAdded ? Colors.orange : Colors.tealAccent,
                      size: 28,
                    ),
                  ),
                )),
          ],
        ),
      ],
    );
  }

  void _showMosqueInfo(Mosque mosque) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.mosque,
                    color: mosque.isUserAdded ? Colors.orange : cs.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(mosque.name,
                      style: TextStyle(
                          color: cs.onSurface,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l10n.geofenceRadius(mosque.radiusMeters.toInt()),
                style:
                    TextStyle(color: cs.onSurface.withValues(alpha: 0.6))),
            Text(
              '${mosque.latitude.toStringAsFixed(5)}, ${mosque.longitude.toStringAsFixed(5)}',
              style: TextStyle(
                  color: cs.onSurface.withValues(alpha: 0.4), fontSize: 12),
            ),
            if (mosque.isUserAdded) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(l10n.edit),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _editMosque(mosque);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red)),
                      icon: const Icon(Icons.delete_outline),
                      label: Text(l10n.remove),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _deleteMosque(mosque);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildList(AppLocalizations l10n, ColorScheme cs) {
    if (_nearby.isEmpty) {
      return Center(
        child: Text(l10n.noMosquesFound,
            textAlign: TextAlign.center,
            style: TextStyle(color: cs.onSurface.withValues(alpha: 0.5))),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _nearby.length,
      itemBuilder: (_, i) {
        final m = _nearby[i];
        final dist = MosqueService.distanceMeters(
            _userLocation.latitude, _userLocation.longitude,
            m.latitude, m.longitude);
        final distStr = dist < 1000
            ? l10n.metersAway(dist.toInt())
            : l10n.kmAway((dist / 1000).toStringAsFixed(1));

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: Icon(Icons.mosque,
                color: m.isUserAdded ? Colors.orange : cs.primary),
            title: Text(m.name,
                style: TextStyle(color: cs.onSurface)),
            subtitle: Text(distStr,
                style: TextStyle(
                    color: cs.onSurface.withValues(alpha: 0.5),
                    fontSize: 12)),
            trailing: m.isUserAdded
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined,
                            color: Colors.teal),
                        onPressed: () => _editMosque(m),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.redAccent),
                        onPressed: () => _deleteMosque(m),
                      ),
                    ],
                  )
                : null,
            onTap: () {
              _tabController.animateTo(0);
              _mapController.move(LatLng(m.latitude, m.longitude), 16);
            },
          ),
        );
      },
    );
  }
}
