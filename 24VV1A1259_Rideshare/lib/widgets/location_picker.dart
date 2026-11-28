import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../models/location_selection.dart';
import '../services/nominatim_service.dart';
import '../theme/app_colors.dart';

class LocationPicker {
  static Future<LocationSelection?> pick(
    BuildContext context, {
    required String actionLabel,
    LocationSelection? initialSelection,
  }) {
    return Navigator.of(context).push<LocationSelection>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _LocationPickerPage(
          actionLabel: actionLabel,
          initialSelection: initialSelection,
        ),
      ),
    );
  }
}

class _LocationPickerPage extends StatefulWidget {
  final String actionLabel;
  final LocationSelection? initialSelection;

  const _LocationPickerPage({
    required this.actionLabel,
    required this.initialSelection,
  });

  @override
  State<_LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<_LocationPickerPage> {
  static const _defaultMapCenter = LatLng(17.6868, 83.2185);
  static const _tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const _coordinateDigits = 6;

  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _reverseGeocodeDebounce;
  late LatLng _center;
  late bool _hasSelection;
  late String? _address;
  bool _isSearching = false;
  bool _isLocating = false;
  bool _isResolvingAddress = false;
  bool _mapReady = false;
  double _zoom = 14;
  String? _lookupError;
  String? _tileError;
  int _lookupGeneration = 0;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialSelection;
    _center = initial == null
        ? _defaultMapCenter
        : LatLng(initial.latitude, initial.longitude);
    _hasSelection = initial != null;
    _address = initial?.address;
  }

  @override
  void dispose() {
    _reverseGeocodeDebounce?.cancel();
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _onMapPositionChanged(MapCamera camera, bool hasGesture) {
    _zoom = camera.zoom;
    if (!hasGesture) return;
    _selectPoint(camera.center, resolveAddress: true);
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    _mapController.move(point, _zoom);
    _selectPoint(point, resolveAddress: true);
  }

  void _selectPoint(LatLng point, {required bool resolveAddress}) {
    if (!mounted) return;
    setState(() {
      _center = point;
      _hasSelection = true;
      _lookupError = null;
      if (resolveAddress) {
        _address = null;
        _isResolvingAddress = true;
      }
    });
    if (resolveAddress) _scheduleReverseGeocode(point);
  }

  void _scheduleReverseGeocode(LatLng point) {
    final generation = ++_lookupGeneration;
    _reverseGeocodeDebounce?.cancel();
    _reverseGeocodeDebounce = Timer(const Duration(milliseconds: 900), () {
      _resolveAddress(point, generation);
    });
  }

  Future<void> _resolveAddress(LatLng point, int generation) async {
    try {
      final address = await NominatimService.reverseGeocode(point);
      if (!mounted || generation != _lookupGeneration) return;
      setState(() {
        _address = address;
        _isResolvingAddress = false;
      });
    } catch (error) {
      if (!mounted || generation != _lookupGeneration) return;
      setState(() {
        _address = null;
        _isResolvingAddress = false;
        _lookupError = nominatimErrorMessage(error);
      });
    }
  }

  Future<void> _searchAddress() async {
    final query = _searchController.text.trim();
    if (query.isEmpty || _isSearching || _isLocating || !_mapReady) return;
    FocusScope.of(context).unfocus();
    final generation = ++_lookupGeneration;
    setState(() {
      _isSearching = true;
      _lookupError = null;
    });
    try {
      final result = await NominatimService.search(query);
      if (!mounted) return;
      if (generation != _lookupGeneration) {
        setState(() => _isSearching = false);
        return;
      }
      if (result == null) {
        setState(() {
          _lookupError =
              'No matching place found. Try a more specific address.';
          _isSearching = false;
        });
        return;
      }
      _reverseGeocodeDebounce?.cancel();
      _lookupGeneration++;
      setState(() {
        _center = LatLng(result.latitude, result.longitude);
        _hasSelection = true;
        _address = result.address;
        _isResolvingAddress = false;
        _isSearching = false;
      });
      _mapController.move(
        LatLng(result.latitude, result.longitude),
        _zoom < 15 ? 15 : _zoom,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _lookupError = nominatimErrorMessage(error);
        _isSearching = false;
      });
    }
  }

  Future<void> _useCurrentLocation() async {
    if (_isLocating || _isSearching || !_mapReady) return;
    final generation = ++_lookupGeneration;
    setState(() {
      _isLocating = true;
      _lookupError = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const LocationServiceDisabledException();
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw const PermissionDeniedException(
          'Location permission was denied.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        throw const PermissionDeniedException(
          'Location permission is blocked in device or browser settings.',
        );
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return;
      if (generation != _lookupGeneration) {
        setState(() => _isLocating = false);
        return;
      }
      final point = LatLng(position.latitude, position.longitude);
      _reverseGeocodeDebounce?.cancel();
      _lookupGeneration++;
      setState(() {
        _center = point;
        _hasSelection = true;
        _address = null;
        _isResolvingAddress = true;
        _isLocating = false;
      });
      _mapController.move(point, _zoom < 15 ? 15 : _zoom);
      await _resolveAddress(point, _lookupGeneration);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLocating = false;
        _lookupError = locationErrorMessage(error);
      });
    }
  }

  void _confirm() {
    if (!_hasSelection) return;
    Navigator.of(context).pop(
      LocationSelection(
        address: !_isResolvingAddress && _address?.trim().isNotEmpty == true
            ? _address!.trim()
            : _formatCoordinates(_center),
        latitude: _center.latitude,
        longitude: _center.longitude,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(widget.actionLabel),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textDark,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _searchAddress(),
                      decoration: InputDecoration(
                        hintText: 'Enter an address to search',
                        prefixIcon: const Icon(Icons.search_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Search address',
                    onPressed: !_mapReady || _isSearching || _isLocating
                        ? null
                        : _searchAddress,
                    icon: _isSearching
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.search_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _center,
                      initialZoom: 14,
                      onMapReady: () {
                        if (mounted) setState(() => _mapReady = true);
                      },
                      onPositionChanged: _onMapPositionChanged,
                      onTap: _onMapTap,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: _tileUrl,
                        userAgentPackageName: 'RideShareDemo',
                        errorTileCallback: (tile, error, stackTrace) {
                          if (!mounted || _tileError != null) return;
                          setState(() {
                            _tileError =
                                'Map tiles are unavailable. Check your internet connection.';
                          });
                        },
                      ),
                    ],
                  ),
                  IgnorePointer(
                    child: Icon(
                      Icons.location_pin,
                      size: 46,
                      color: _hasSelection
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                  ),
                  Positioned(
                    right: 16,
                    top: 16,
                    child: FilledButton.tonalIcon(
                      onPressed: !_mapReady || _isLocating || _isSearching
                          ? null
                          : _useCurrentLocation,
                      icon: _isLocating
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location_rounded),
                      label: const Text('Use my current location'),
                    ),
                  ),
                  if (_tileError != null)
                    Positioned(
                      left: 16,
                      right: 16,
                      top: 72,
                      child: Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            _tileError!,
                            style: TextStyle(color: AppColors.textDark),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        child: Text(
                          '© OpenStreetMap contributors · openstreetmap.org/copyright',
                          style: TextStyle(fontSize: 10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _buildSelectionPanel(),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionPanel() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _hasSelection
                ? (_isResolvingAddress
                      ? 'Finding address...'
                      : _address ?? 'Address unavailable for this point')
                : 'Pan the map, tap a point, or search for an address.',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (_hasSelection) ...[
            const SizedBox(height: 4),
            Text(
              '${_center.latitude.toStringAsFixed(_coordinateDigits)}, '
              '${_center.longitude.toStringAsFixed(_coordinateDigits)}',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
          if (_isResolvingAddress) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
          if (_lookupError != null) ...[
            const SizedBox(height: 8),
            Text(
              _lookupError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _hasSelection ? _confirm : null,
            child: Text(widget.actionLabel),
          ),
        ],
      ),
    );
  }
}

String locationErrorMessage(Object error) {
  if (error is LocationServiceDisabledException) {
    return 'Location services are off. Enable them or search for an address.';
  }
  if (error is PermissionDeniedException) {
    return error.message ??
        'Location permission was denied. Allow it in your browser or device settings.';
  }
  if (error is TimeoutException) {
    return 'Your current location could not be found in time. Try again.';
  }
  if (error is UnsupportedError) {
    return 'Current location is not supported on this platform.';
  }
  return 'Unable to get your current location: $error';
}

String _formatCoordinates(LatLng point) =>
    '${point.latitude.toStringAsFixed(_LocationPickerPageState._coordinateDigits)}, '
    '${point.longitude.toStringAsFixed(_LocationPickerPageState._coordinateDigits)}';
