// Map picker view for selecting an event address and coordinates.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Allows choosing event coordinates on a map or from device location.
class MapLocationPickerScreen extends StatefulWidget {
  final LatLng? initialLocation;

  const MapLocationPickerScreen({super.key, this.initialLocation});

  @override
  State<MapLocationPickerScreen> createState() =>
      _MapLocationPickerScreenState();
}

/// Manages selected coordinates, camera position, and location permission errors.
class _MapLocationPickerScreenState extends State<MapLocationPickerScreen> {
  // A fallback center point (Linköping) for users who don't share their location.
  static const LatLng _fallbackCenter = LatLng(58.4108, 15.6214);

  final MapController _mapController = MapController();

  LatLng? _selectedLocation;
  LatLng _mapCenter = _fallbackCenter;
  bool _isLoadingCurrentLocation = false;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    _selectedLocation = widget.initialLocation;
    // Center the map on the initial location if provided, otherwise use the fallback center.
    _mapCenter = widget.initialLocation ?? _fallbackCenter;

    // If no initial location is given, attempt to move the map to the user's current location.
    if (widget.initialLocation == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _moveToCurrentLocation();
      });
    }
  }

  /// Requests usable location access and centers the map on the device.
  Future<void> _moveToCurrentLocation() async {
    setState(() {
      _isLoadingCurrentLocation = true;
      _locationError = null;
    });

    try {
      // Verify that device location is enabled before requesting coordinates.
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled.');
      }

      // Ask for permission only when the current permission state requires it.
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission was not granted.');
      }

      // Retrieve the current position and update the map center and selected location.
      final position = await Geolocator.getCurrentPosition();
      final location = LatLng(position.latitude, position.longitude);

      if (!mounted) {
        return;
      }

      setState(() {
        _mapCenter = location;
        _selectedLocation ??= location;
      });

      // Move the map camera after state is updated so marker and map stay aligned.
      _mapController.move(location, 15);
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _locationError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingCurrentLocation = false;
        });
      }
    }
  }

  /// Updates the marker to the map point selected by the user.
  void _selectLocation(LatLng point) {
    setState(() {
      _selectedLocation = point;
    });
  }

  /// Displays coordinates with enough precision for an event meeting point.
  String _formatCoordinates(LatLng point) {
    return '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final mediaQuery = MediaQuery.of(context);
    final isCompactWidth = mediaQuery.size.width < 520;
    final bottomSafePadding = mediaQuery.padding.bottom;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick Location'),
        actions: [
          TextButton(
            // The "Use" button confirms the selected location and returns it to the previous screen.
            onPressed: _selectedLocation == null
                ? null
                : () => Navigator.of(context).pop(_selectedLocation),
            child: const Text('Use'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _mapCenter,
                initialZoom: 13,
                // Allow tapping on the map to select a location, passing the tapped coordinates to _selectLocation.
                onTap: (_, point) => _selectLocation(point),
              ),
              children: [
                // Use OpenStreetMap tiles with a user agent to avoid request rejections.
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.socialu',
                ),
                MarkerLayer(
                  markers: [
                    if (_selectedLocation != null)
                      Marker(
                        point: _selectedLocation!,
                        width: 48,
                        height: 48,
                        child: const Icon(
                          Icons.location_on,
                          size: 40,
                          color: Colors.redAccent,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomSafePadding),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(
                top: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Show the selected coordinates or a prompt if none is selected, styled for emphasis.
                Text(
                  _selectedLocation == null
                      ? 'Tap on the map to choose an event location.'
                      : _formatCoordinates(_selectedLocation!),
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                // Display any location errors below the coordinates in red to alert the user.
                if (_locationError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _locationError!,
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                ],
                const SizedBox(height: 12),
                // Show the "Current location" and "Use this spot" buttons side by side on
                // wide screens, or stacked on narrow screens for better accessibility.
                if (isCompactWidth) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      // The "Current location" button attempts to center the map on the user's
                      // device location, and is disabled while loading.
                      onPressed: _isLoadingCurrentLocation
                          ? null
                          : _moveToCurrentLocation,
                      icon: _isLoadingCurrentLocation
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                      label: const Text('Current location'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      // The "Use this spot" button confirms the selected location and
                      // returns it to the previous screen, and is disabled if no location is selected.
                      onPressed: _selectedLocation == null
                          ? null
                          : () => Navigator.of(context).pop(_selectedLocation),
                      icon: const Icon(Icons.check),
                      label: const Text('Use this spot'),
                    ),
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          // The "Current location" button attempts to center the map on the user's
                          // device location, and is disabled while loading.
                          onPressed: _isLoadingCurrentLocation
                              ? null
                              : _moveToCurrentLocation,
                          icon: _isLoadingCurrentLocation
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.my_location),
                          label: const Text('Current location'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          // The "Use this spot" button confirms the selected location and
                          // returns it to the previous screen, and is disabled if no location is selected.
                          onPressed: _selectedLocation == null
                              ? null
                              : () => Navigator.of(
                                  context,
                                ).pop(_selectedLocation),
                          icon: const Icon(Icons.check),
                          label: const Text('Use this spot'),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
