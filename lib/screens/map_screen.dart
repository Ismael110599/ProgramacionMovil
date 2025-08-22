import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../../services/location_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final LocationService _locationService = LocationService.instance;
  GoogleMapController? _mapController;
  Position? _currentPosition;
  StreamSubscription<Position>? _positionSubscription;
  bool _isLoading = true;
  String _statusMessage = 'Obteniendo ubicación...';

  // Marcadores del mapa
  final Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _initializeLocation();
  }

  @override
  void dispose() {
    _locationService.stopLocationStream();
    _positionSubscription?.cancel();
    super.dispose();
  }

  /// Inicializa la ubicación y el stream
  Future<void> _initializeLocation() async {
    try {
      // Obtener ubicación inicial
      final position = await _locationService.getCurrentPosition();
      
      if (position != null) {
        setState(() {
          _currentPosition = position;
          _isLoading = false;
          _statusMessage = 'Ubicación obtenida';
        });

        _updateMarker(position);
        _startLocationUpdates();
      } else {
        setState(() {
          _isLoading = false;
          _statusMessage = 'Error obteniendo ubicación';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'Error: $e';
      });
    }
  }

  /// Inicia las actualizaciones de ubicación en tiempo real
  void _startLocationUpdates() {
    _positionSubscription = _locationService.startLocationStream().listen(
      (position) {
        setState(() {
          _currentPosition = position;
          _statusMessage = 'Ubicación actualizada';
        });
        _updateMarker(position);
        _animateToPosition(position);
      },
      onError: (error) {
        setState(() {
          _statusMessage = 'Error actualizando ubicación: $error';
        });
      },
    );
  }

  /// Actualiza el marcador en el mapa
  void _updateMarker(Position position) {
    final marker = Marker(
      markerId: const MarkerId('current_location'),
      position: LatLng(position.latitude, position.longitude),
      infoWindow: InfoWindow(
        title: 'Mi Ubicación',
        snippet: 'Lat: ${position.latitude.toStringAsFixed(6)}, '
                 'Lng: ${position.longitude.toStringAsFixed(6)}',
      ),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
    );

    setState(() {
      _markers.clear();
      _markers.add(marker);
    });
  }

  /// Anima la cámara a la nueva posición
  void _animateToPosition(Position position) {
    _mapController?.animateCamera(
      CameraUpdate.newLatLng(
        LatLng(position.latitude, position.longitude),
      ),
    );
  }

  /// Centra el mapa en la ubicación actual
  void _centerOnCurrentLocation() {
    if (_currentPosition != null) {
      _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(
              _currentPosition!.latitude,
              _currentPosition!.longitude,
            ),
            zoom: 18.0,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Geolocalizador'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 2,
      ),
      body: _isLoading
          ? _buildLoadingWidget()
          : _currentPosition == null
              ? _buildErrorWidget()
              : _buildMapWidget(),
      floatingActionButton: _currentPosition != null
          ? FloatingActionButton(
              onPressed: _centerOnCurrentLocation,
              backgroundColor: Colors.blue,
              child: const Icon(Icons.my_location, color: Colors.white),
            )
          : null,
    );
  }

  /// Widget de carga
  Widget _buildLoadingWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            _statusMessage,
            style: const TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  /// Widget de error
  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.location_off, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            _statusMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _initializeLocation,
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  /// Widget del mapa
  Widget _buildMapWidget() {
    return Column(
      children: [
        // Información de ubicación
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: Colors.blue.shade50,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Coordenadas Actuales:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Latitud: ${_currentPosition!.latitude.toStringAsFixed(6)}',
                style: const TextStyle(fontSize: 14),
              ),
              Text(
                'Longitud: ${_currentPosition!.longitude.toStringAsFixed(6)}',
                style: const TextStyle(fontSize: 14),
              ),
              Text(
                'Precisión: ${_currentPosition!.accuracy.toStringAsFixed(2)}m',
                style: const TextStyle(fontSize: 14),
              ),
            ],
          ),
        ),
        // Mapa
        Expanded(
          child: GoogleMap(
            onMapCreated: (GoogleMapController controller) {
              _mapController = controller;
            },
            initialCameraPosition: CameraPosition(
              target: LatLng(
                _currentPosition!.latitude,
                _currentPosition!.longitude,
              ),
              zoom: 18.0,
            ),
            markers: _markers,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: true,
            mapType: MapType.normal,
          ),
        ),
      ],
    );
  }
}