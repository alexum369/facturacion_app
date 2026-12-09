/// Opción de un catálogo del API ({codigo, nombre}).
/// Ojo: el API devuelve `codigo` como número en algunos catálogos y texto en otros.
class OpcionCatalogo {
  const OpcionCatalogo(this.codigo, this.nombre);
  final String codigo;
  final String nombre;

  int? get codigoInt => int.tryParse(codigo);

  factory OpcionCatalogo.fromJson(Map<String, dynamic> j) => OpcionCatalogo('${j['codigo']}', '${j['nombre']}');
}

/// Datos de un contribuyente consultado en la DGII.
class Contribuyente {
  const Contribuyente({
    required this.rnc,
    required this.nombre,
    this.nombreComercial,
    this.estado,
    this.actividad,
    this.facturadorElectronico,
  });

  final String rnc;
  final String nombre;
  final String? nombreComercial;
  final String? estado;
  final String? actividad;
  final String? facturadorElectronico;

  factory Contribuyente.fromJson(Map<String, dynamic> j) => Contribuyente(
    rnc: '${j['rnc']}',
    nombre: j['nombre'] ?? '',
    nombreComercial: j['nombre_comercial'] as String?,
    estado: j['estado'] as String?,
    actividad: j['actividad_economica'] as String?,
    facturadorElectronico: j['facturador_electronico'] as String?,
  );
}
