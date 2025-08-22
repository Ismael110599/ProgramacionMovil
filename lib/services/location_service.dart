import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

class LocationService {
  static LocationService? _instance;
  static LocationService get instance => _instance ??= LocationService._();
  LocationService._();

  StreamController<Position>? _positionController;
  StreamSubscription<Position>? _positionSubscription;

  /// Solicita permisos de ubicación
  Future<bool> requestLocationPermission() async {
    final status = await Permission.location.request();
    return status.isGranted;
  }

  /// Verifica si los servicios de ubicación están habilitados
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Obtiene la posición actual del usuario
  Future<Position?> getCurrentPosition() async {
    try {
      // Verificar servicios de ubicación
      if (!await isLocationServiceEnabled()) {
        throw Exception('Los servicios de ubicación están deshabilitados');
      }

      // Solicitar permisos
      if (!await requestLocationPermission()) {
        throw Exception('Permisos de ubicación denegados');
      }

      // Obtener posición actual
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      return position;
    } catch (e) {
      print('Error obteniendo ubicación: $e');
      return null;
    }
  }

  /// Inicia el stream de ubicación en tiempo real
  Stream<Position> startLocationStream() {
    _positionController = StreamController<Position>.broadcast();

    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Actualizar cada 10 metros
    );

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (position) {
        _positionController?.add(position);
      },
      onError: (error) {
        print('Error en stream de ubicación: $error');
        _positionController?.addError(error);
      },
    );

    return _positionController!.stream;
  }

  /// Detiene el stream de ubicación
  void stopLocationStream() {
    _positionSubscription?.cancel();
    _positionController?.close();
    _positionController = null;
    _positionSubscription = null;
  }

  /// Calcula la distancia entre dos puntos
  double calculateDistance(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }
}