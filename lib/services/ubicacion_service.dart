import 'package:geolocator/geolocator.dart';

import '../core/api_exception.dart';

/// Ubicación real del teléfono (el API exige latitud/longitud al emitir).
class UbicacionService {
  UbicacionService._();
  static final instance = UbicacionService._();

  Position? ultima;

  /// Pide permiso si hace falta y devuelve la posición actual del GPS.
  Future<Position> actual() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw ApiException('Active la ubicación (GPS) del teléfono para emitir la factura.');
    }
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied) {
      throw ApiException('Sin permiso de ubicación no se puede emitir la factura.');
    }
    if (permiso == LocationPermission.deniedForever) {
      throw ApiException(
        'El permiso de ubicación está bloqueado. Actívelo en Ajustes > Apps > eFactura ITLA > Permisos.',
      );
    }
    try {
      ultima = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
      );
    } catch (_) {
      // Sin señal a tiempo: usa la última conocida del sistema si existe.
      ultima = await Geolocator.getLastKnownPosition();
      if (ultima == null) {
        throw ApiException('No se pudo obtener la ubicación. Intente en un lugar con mejor señal.');
      }
    }
    return ultima!;
  }

  Future<void> abrirAjustes() => Geolocator.openAppSettings();
}
