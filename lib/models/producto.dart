import 'pagina.dart';

/// Producto o servicio del catálogo del usuario.
class Producto {
  const Producto({
    this.id,
    required this.nombre,
    required this.precio,
    this.codigo,
    this.descripcion,
    this.categoria,
    this.tasaItbis = 18,
    this.unidadMedida = 47,
    this.unidadNombre,
    this.bienServicio = 1,
    this.imagenUrl,
    this.activo = true,
  });

  final String? id;
  final String nombre;
  final double precio; // sin ITBIS
  final String? codigo;
  final String? descripcion;
  final String? categoria;
  final int tasaItbis; // 18, 16 o 0
  final int unidadMedida; // código DGII (47 = Unidad)
  final String? unidadNombre;
  final int bienServicio; // 1 producto (bien), 2 servicio
  final String? imagenUrl;
  final bool activo;

  bool get esServicio => bienServicio == 2;
  double get precioConItbis => precio * (1 + tasaItbis / 100);

  factory Producto.fromJson(Map<String, dynamic> j) => Producto(
    id: j['id']?.toString(),
    nombre: j['nombre'] ?? '',
    precio: aDouble(j['precio']),
    codigo: j['codigo'] as String?,
    descripcion: j['descripcion'] as String?,
    categoria: j['categoria'] as String?,
    tasaItbis: aInt(j['tasa_itbis'], 18),
    unidadMedida: aInt(j['unidad_medida'], 47),
    unidadNombre: j['unidad_nombre'] as String?,
    bienServicio: aInt(j['bien_servicio'], 1),
    imagenUrl: j['imagen_url'] as String?,
    activo: j['activo'] != false,
  );

  Map<String, dynamic> toJson() => {
    'nombre': nombre,
    'precio': precio,
    'codigo': codigo ?? '',
    'descripcion': descripcion ?? '',
    'categoria': categoria ?? '',
    'tasa_itbis': tasaItbis,
    'unidad_medida': unidadMedida,
    'bien_servicio': bienServicio,
    'activo': activo,
  };
}
