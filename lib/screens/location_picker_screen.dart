import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../design/app_design.dart';

/// Result of picking a place on the map.
typedef PickedPlace = ({double lat, double lng, double radius});

/// Full-screen map for choosing the centre and radius of a location reminder.
///
/// Uses OpenStreetMap raster tiles (free, no API key). Tap anywhere to drop the
/// pin; the translucent circle shows the geofence radius in real metres.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({
    super.key,
    this.initial,
    this.initialRadius = 150,
    this.initialCenter,
  });

  /// A previously chosen point, if editing.
  final LatLng? initial;

  /// Starting radius in metres.
  final double initialRadius;

  /// Where to centre the map before anything is picked.
  final LatLng? initialCenter;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  final MapController _map = MapController();
  final TextEditingController _search = TextEditingController();

  static const double _minRadius = 50;
  static const double _maxRadius = 1000;

  LatLng? _point;
  double _radius = 150;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _point = widget.initial;
    _radius = widget.initialRadius.clamp(_minRadius, _maxRadius);
    if (widget.initial == null) _centreOnCurrentLocation();
  }

  Future<void> _centreOnCurrentLocation() async {
    try {
      final Position? last = await Geolocator.getLastKnownPosition();
      if (last == null || !mounted) return;
      _map.move(LatLng(last.latitude, last.longitude), 15);
    } catch (_) {
      // Keep the default centre; the user can search or drag.
    }
  }

  Future<void> _runSearch() async {
    final String query = _search.text.trim();
    if (query.isEmpty) return;
    setState(() => _searching = true);
    try {
      final List<Location> results = await Geocoding().locationFromAddress(
        query,
      );
      if (!mounted) return;
      if (results.isEmpty) {
        _snack('No match for "$query".');
        return;
      }
      final Location first = results.first;
      final LatLng target = LatLng(first.latitude, first.longitude);
      setState(() => _point = target);
      _map.move(target, 15);
    } catch (_) {
      if (mounted) _snack("Couldn't search right now.");
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _snack(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LatLng centre =
        _point ??
        widget.initialCenter ??
        const LatLng(51.5074, -0.1278); // London as a last resort.

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick a place'),
        actions: [
          TextButton(
            onPressed: _point == null
                ? null
                : () => Navigator.pop(context, (
                    lat: _point!.latitude,
                    lng: _point!.longitude,
                    radius: _radius,
                  )),
            child: const Text('Done'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _runSearch(),
              decoration: InputDecoration(
                hintText: 'Search an address or place',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        icon: const Icon(Icons.arrow_forward_rounded),
                        onPressed: _runSearch,
                      ),
              ),
            ),
          ),
          Expanded(
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: centre,
                initialZoom: 15,
                onTap: (TapPosition _, LatLng point) =>
                    setState(() => _point = point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.medai',
                ),
                if (_point != null)
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: _point!,
                        radius: _radius,
                        useRadiusInMeter: true,
                        color: AppColors.primary.withValues(alpha: 0.15),
                        borderColor: AppColors.primary,
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                if (_point != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _point!,
                        width: 40,
                        height: 40,
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.location_on,
                          color: AppColors.primary,
                          size: 36,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          _RadiusControls(
            radius: _radius,
            min: _minRadius,
            max: _maxRadius,
            enabled: _point != null,
            onChanged: (double value) => setState(() => _radius = value),
          ),
        ],
      ),
    );
  }
}

class _RadiusControls extends StatelessWidget {
  const _RadiusControls({
    required this.radius,
    required this.min,
    required this.max,
    required this.enabled,
    required this.onChanged,
  });

  final double radius;
  final double min;
  final double max;
  final bool enabled;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Radius', style: text.titleMedium),
                const Spacer(),
                Text(
                  '${radius.round()} m',
                  style: text.titleMedium?.copyWith(color: AppColors.primary),
                ),
              ],
            ),
            Slider(
              value: radius,
              min: min,
              max: max,
              divisions: ((max - min) / 25).round(),
              label: '${radius.round()} m',
              onChanged: enabled ? onChanged : null,
            ),
            Text(
              enabled
                  ? 'Tap the map to move the pin.'
                  : 'Tap the map to drop a pin.',
              style: text.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
