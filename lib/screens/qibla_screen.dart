import 'dart:async';
import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mosque_silence/gen_l10n/app_localizations.dart';

class QiblaScreen extends StatefulWidget {
  final Position? initialPosition;
  const QiblaScreen({super.key, this.initialPosition});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  double? _qiblaBearing;
  double? _deviceHeading;
  bool _compassAvailable = true;
  bool _loadingLocation = true;
  StreamSubscription<CompassEvent>? _compassSub;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    Position? pos = widget.initialPosition;
    if (pos == null) {
      try {
        pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 10),
        );
      } catch (_) {}
    }

    if (pos != null) {
      final coords = Coordinates(pos.latitude, pos.longitude);
      final bearing = Qibla(coords).direction;
      if (mounted) setState(() => _qiblaBearing = bearing);
    }

    if (mounted) setState(() => _loadingLocation = false);

    _compassSub = FlutterCompass.events?.listen((event) {
      if (event.heading == null) {
        if (mounted) setState(() => _compassAvailable = false);
      } else {
        if (mounted) setState(() => _deviceHeading = event.heading);
      }
    });
  }

  @override
  void dispose() {
    _compassSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.qibla)),
      body: _loadingLocation
          ? const Center(child: CircularProgressIndicator())
          : !_compassAvailable
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      l10n.qiblaCompassError,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: cs.onSurface.withValues(alpha: 0.6),
                          fontSize: 16),
                    ),
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      l10n.qiblaDirection,
                      style: TextStyle(
                          color: cs.onSurface.withValues(alpha: 0.6),
                          fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    if (_qiblaBearing != null)
                      Text(
                        l10n.qiblaDegrees(
                            _qiblaBearing!.toStringAsFixed(1)),
                        style: TextStyle(
                          color: cs.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    const SizedBox(height: 40),
                    _buildCompass(cs),
                    const SizedBox(height: 40),
                    Text(
                      l10n.qiblaCompassHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: cs.onSurface.withValues(alpha: 0.5),
                          fontSize: 13),
                    ),
                  ],
                ),
    );
  }

  Widget _buildCompass(ColorScheme cs) {
    final rotation = _qiblaBearing != null && _deviceHeading != null
        ? (_qiblaBearing! - _deviceHeading!) * math.pi / 180.0
        : 0.0;

    return Center(
      child: SizedBox(
        width: 280,
        height: 280,
        child: CustomPaint(
          painter: _CompassPainter(
            rotation: rotation,
            primary: cs.primary,
            surface: cs.surface,
            onSurface: cs.onSurface,
          ),
          child: Center(
            child: Icon(Icons.mosque, color: cs.primary, size: 32),
          ),
        ),
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  final double rotation;
  final Color primary;
  final Color surface;
  final Color onSurface;

  _CompassPainter({
    required this.rotation,
    required this.primary,
    required this.surface,
    required this.onSurface,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = size.width / 2;

    // ── background circle ────────────────────────────────────────
    canvas.drawCircle(
      Offset(cx, cy),
      radius - 1,
      Paint()..color = surface,
    );
    canvas.drawCircle(
      Offset(cx, cy),
      radius - 1,
      Paint()
        ..color = onSurface.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // ── cardinal tick marks ──────────────────────────────────────
    final tickPaint = Paint()
      ..color = onSurface.withValues(alpha: 0.2)
      ..strokeWidth = 1.5;
    for (int i = 0; i < 36; i++) {
      final angle = i * 10 * math.pi / 180;
      final isMain = i % 9 == 0;
      final inner = radius * (isMain ? 0.82 : 0.88);
      final outer = radius * 0.94;
      canvas.drawLine(
        Offset(cx + inner * math.sin(angle), cy - inner * math.cos(angle)),
        Offset(cx + outer * math.sin(angle), cy - outer * math.cos(angle)),
        tickPaint,
      );
    }

    // ── cardinal labels ──────────────────────────────────────────
    const labels = ['N', 'E', 'S', 'W'];
    final labelAngles = [0.0, 90.0, 180.0, 270.0];
    final labelR = radius * 0.70;
    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (int i = 0; i < 4; i++) {
      final rad = labelAngles[i] * math.pi / 180;
      final x = cx + labelR * math.sin(rad);
      final y = cy - labelR * math.cos(rad);
      tp.text = TextSpan(
        text: labels[i],
        style: TextStyle(
          color: i == 0
              ? primary.withValues(alpha: 0.8)
              : onSurface.withValues(alpha: 0.45),
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      );
      tp.layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
    }

    // ── needle (rotates around centre) ───────────────────────────
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(rotation);

    const needleW = 6.0;
    const topLen = 90.0;
    const botLen = 50.0;

    // top arm (points to Mecca) — gradient via shader
    final rect = Rect.fromLTRB(-needleW / 2, -topLen, needleW / 2, 0);
    final needlePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [primary, primary.withValues(alpha: 0.3)],
      ).createShader(rect);
    final topRRect =
        RRect.fromRectAndRadius(rect, const Radius.circular(4));
    canvas.drawRRect(topRRect, needlePaint);

    // bottom tail
    final botRect = Rect.fromLTRB(-needleW / 2, 0, needleW / 2, botLen);
    canvas.drawRRect(
      RRect.fromRectAndRadius(botRect, const Radius.circular(4)),
      Paint()..color = onSurface.withValues(alpha: 0.2),
    );

    canvas.restore();

    // ── center dot (on top of needle) ────────────────────────────
    canvas.drawCircle(
      Offset(cx, cy),
      7,
      Paint()..color = primary,
    );
    canvas.drawCircle(
      Offset(cx, cy),
      4,
      Paint()..color = surface,
    );
  }

  @override
  bool shouldRepaint(_CompassPainter old) =>
      old.rotation != rotation ||
      old.primary != primary ||
      old.onSurface != onSurface;
}
