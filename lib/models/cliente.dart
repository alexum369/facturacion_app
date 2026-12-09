import 'pagina.dart';

/// Cliente (receptor de las facturas).
class Cliente {
  const Cliente({
    this.id,
    required this.nombre,
    this.rnc,
    this.nombreComercial,
    this.telefono,
    this.correo,
    this.direccion,
    this.latitud,
    this.longitud,
    this.notas,
  });

  final String? id;
  final String nombre;
  final String? rnc;
  final String? nombreComercial;
  final String? telefono;
  final String? correo;
  final String? direccion;
  final double? latitud;
  final double? longitud;
  final String? notas;

  bool get tieneRnc => (rnc ?? '').isNotEmpty;

  factory Cliente.fromJson(Map<String, dynamic> j) => Cliente(
    id: j['id']?.toString(),
    nombre: j['nombre'] ?? '',
    rnc: j['rnc'] as String?,
    nombreComercial: j['nombre_comercial'] as String?,
    telefono: j['telefono'] as String?,
    correo: j['correo'] as String?,
    direccion: j['direccion'] as String?,
    latitud: aDoubleONull(j['latitud']),
    longitud: aDoubleONull(j['longitud']),
    notas: j['notas'] as String?,
  );

  /// Cuerpo para POST/PUT. Los vacíos se envían como "" para poder borrarlos al editar.
  Map<String, dynamic> toJson() => {
    'nombre': nombre,
    'rnc': rnc ?? '',
    'nombre_comercial': nombreComercial ?? '',
    'telefono': telefono ?? '',
    'correo': correo ?? '',
    'direccion': direccion ?? '',
    'notas': notas ?? '',
    if (latitud != null) 'latitud': latitud,
    if (longitud != null) 'longitud': longitud,
  };
}
