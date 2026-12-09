import 'package:flutter/material.dart';

import 'pagina.dart';
import 'producto.dart';

/// Tipos de e-CF que la app permite emitir.
const tiposEcf = <String, String>{
  '31': 'Crédito Fiscal',
  '32': 'Consumo',
  '44': 'Regímenes Especiales',
  '45': 'Gubernamental',
};

/// Estados DGII con su color e icono para la interfaz.
class EstadoDgii {
  EstadoDgii._();

  static String nombre(String? e) => switch (e) {
    'aceptado' => 'Aceptado',
    'aceptado_obs' => 'Aceptado condicional',
    'rechazado' => 'Rechazado',
    'enviado' => 'En proceso (enviado)',
    _ => e ?? '—',
  };

  static Color color(String? e) => switch (e) {
    'aceptado' => const Color(0xFF2E7D32),
    'aceptado_obs' => const Color(0xFFEF6C00),
    'rechazado' => const Color(0xFFC62828),
    _ => const Color(0xFF1565C0),
  };

  static IconData icono(String? e) => switch (e) {
    'aceptado' => Icons.check_circle,
    'aceptado_obs' => Icons.info,
    'rechazado' => Icons.cancel,
    _ => Icons.hourglass_top,
  };

  static bool esFinal(String? e) => e != null && e != 'enviado';
}

/// Línea de una factura ya emitida.
class FacturaItem {
  const FacturaItem({
    required this.linea,
    required this.descripcion,
    required this.cantidad,
    required this.precioUnitario,
    this.descuento = 0,
    this.tasaItbis = 18,
    this.itbis = 0,
    this.subtotal = 0,
  });

  final int linea;
  final String descripcion;
  final double cantidad;
  final double precioUnitario;
  final double descuento;
  final int tasaItbis;
  final double itbis;
  final double subtotal;

  factory FacturaItem.fromJson(Map<String, dynamic> j) => FacturaItem(
    linea: aInt(j['linea'], 0),
    descripcion: '${j['descripcion'] ?? ''}',
    cantidad: aDouble(j['cantidad']),
    precioUnitario: aDouble(j['precio_unitario']),
    descuento: aDouble(j['descuento']),
    tasaItbis: aInt(j['tasa_itbis'], 18),
    itbis: aDouble(j['itbis']),
    subtotal: aDouble(j['subtotal']),
  );
}

/// Foto o firma adjunta a una factura.
class Adjunto {
  const Adjunto({required this.id, required this.url, this.categoria, this.descripcion, this.creado});
  final String id;
  final String url;
  final String? categoria;
  final String? descripcion;
  final String? creado;

  factory Adjunto.fromJson(Map<String, dynamic> j) => Adjunto(
    id: '${j['id']}',
    url: '${j['url'] ?? ''}',
    categoria: j['categoria'] as String?,
    descripcion: j['descripcion'] as String?,
    creado: j['creado'] as String?,
  );
}

/// Nota de crédito / débito relacionada a una factura.
class NotaRelacionada {
  const NotaRelacionada(this.id, this.tipoEcf, this.ncf, this.total, this.estado);
  final String id;
  final String tipoEcf;
  final String ncf;
  final double total;
  final String? estado;

  factory NotaRelacionada.fromJson(Map<String, dynamic> j) => NotaRelacionada(
    '${j['id']}',
    '${j['tipo_ecf'] ?? ''}',
    '${j['ncf'] ?? ''}',
    aDouble(j['total']),
    j['estado_dgii'] as String?,
  );
}

/// Factura electrónica (e-CF) emitida.
class Factura {
  const Factura({
    required this.id,
    required this.ncf,
    required this.tipoEcf,
    this.tipoNombre,
    this.fechaEmision,
    this.rncReceptor,
    this.razonSocial,
    this.direccion,
    this.subtotal = 0,
    this.totalItbis = 0,
    this.total = 0,
    this.estado,
    this.trackId,
    this.mensajeDgii,
    this.latitud,
    this.longitud,
    this.qrUrl,
    this.items = const [],
    this.adjuntos = const [],
    this.notas = const [],
    this.saldo,
    this.anulada = false,
    this.creado,
    this.distanciaKm,
  });

  final String id;
  final String ncf;
  final String tipoEcf;
  final String? tipoNombre;
  final String? fechaEmision;
  final String? rncReceptor;
  final String? razonSocial;
  final String? direccion;
  final double subtotal;
  final double totalItbis;
  final double total;
  final String? estado;
  final String? trackId;
  final String? mensajeDgii;
  final double? latitud;
  final double? longitud;
  final String? qrUrl;
  final List<FacturaItem> items;
  final List<Adjunto> adjuntos;
  final List<NotaRelacionada> notas;
  final double? saldo;
  final bool anulada;
  final String? creado;
  final double? distanciaKm;

  String get nombreTipo => tipoNombre ?? tiposEcf[tipoEcf] ?? 'e-CF $tipoEcf';
  String get receptorTexto => (razonSocial ?? '').isNotEmpty ? razonSocial! : 'Consumidor final';
  bool get tieneUbicacion => latitud != null && longitud != null && (latitud != 0 || longitud != 0);
  bool get esNota => tipoEcf == '33' || tipoEcf == '34';
  bool get admiteNotas => !esNota && !anulada && (estado == 'aceptado' || estado == 'aceptado_obs');

  factory Factura.fromJson(Map<String, dynamic> j) {
    final receptor = (j['receptor'] as Map?)?.cast<String, dynamic>() ?? const {};
    final ubic = (j['ubicacion'] as Map?)?.cast<String, dynamic>() ?? const {};
    List<T> lista<T>(String clave, T Function(Map<String, dynamic>) f) =>
        (j[clave] as List? ?? const []).whereType<Map>().map((e) => f(e.cast<String, dynamic>())).toList();

    return Factura(
      id: '${j['id']}',
      ncf: '${j['ncf'] ?? ''}',
      tipoEcf: '${j['tipo_ecf'] ?? ''}',
      tipoNombre: j['tipo_nombre'] as String?,
      fechaEmision: j['fecha_emision'] as String?,
      rncReceptor: receptor['rnc'] as String?,
      razonSocial: receptor['razon_social'] as String?,
      direccion: receptor['direccion'] as String?,
      subtotal: aDouble(j['subtotal']),
      totalItbis: aDouble(j['total_itbis']),
      total: aDouble(j['total']),
      estado: j['estado_dgii'] as String?,
      trackId: j['track_id'] as String?,
      mensajeDgii: j['mensaje_dgii'] as String?,
      latitud: aDoubleONull(ubic['latitud'] ?? j['latitud']),
      longitud: aDoubleONull(ubic['longitud'] ?? j['longitud']),
      qrUrl: j['qr_url'] as String?,
      items: lista('items', FacturaItem.fromJson),
      adjuntos: lista('adjuntos', Adjunto.fromJson),
      notas: lista('notas_relacionadas', NotaRelacionada.fromJson),
      saldo: aDoubleONull(j['saldo']),
      anulada: j['anulada'] == true,
      creado: j['creado'] as String?,
      distanciaKm: aDoubleONull(j['distancia_km']),
    );
  }

  Factura conEstado(String? estado, String? mensaje) =>
      Factura.fromJson({..._json, 'estado_dgii': estado, 'mensaje_dgii': mensaje});

  // Copia mínima para conEstado (evita guardar el JSON original completo).
  Map<String, dynamic> get _json => {
    'id': id,
    'ncf': ncf,
    'tipo_ecf': tipoEcf,
    'tipo_nombre': tipoNombre,
    'fecha_emision': fechaEmision,
    'receptor': {'rnc': rncReceptor, 'razon_social': razonSocial, 'direccion': direccion},
    'subtotal': subtotal,
    'total_itbis': totalItbis,
    'total': total,
    'track_id': trackId,
    'ubicacion': {'latitud': latitud, 'longitud': longitud},
    'qr_url': qrUrl,
    'saldo': saldo,
    'anulada': anulada,
    'creado': creado,
  };
}

/// Línea que el usuario arma en la pantalla "Nueva factura" (todavía no emitida).
class LineaNueva {
  LineaNueva({
    this.producto,
    required this.descripcion,
    required this.precio,
    this.cantidad = 1,
    this.tasaItbis = 18,
    this.descuento = 0,
    this.bienServicio = 1,
    this.unidadMedida = 47,
  });

  factory LineaNueva.deProducto(Producto p, {double cantidad = 1}) => LineaNueva(
    producto: p,
    descripcion: p.nombre,
    precio: p.precio,
    cantidad: cantidad,
    tasaItbis: p.tasaItbis,
    bienServicio: p.bienServicio,
    unidadMedida: p.unidadMedida,
  );

  final Producto? producto;
  String descripcion;
  double precio;
  double cantidad;
  int tasaItbis;
  double descuento;
  int bienServicio;
  int unidadMedida;

  double get importe => precio * cantidad - descuento;
  double get itbis => importe * tasaItbis / 100;

  /// [exento] fuerza ITBIS 0 (tipo 44, regímenes especiales).
  Map<String, dynamic> toJson({bool exento = false}) => {
    // Con producto_id el API completa los datos y lo cuenta en "top productos".
    if (producto?.id != null && !exento) 'producto_id': producto!.id,
    'descripcion': descripcion,
    'cantidad': cantidad,
    'precio_unitario': precio,
    'tasa_itbis': exento ? 0 : tasaItbis,
    'descuento': descuento,
    'bien_servicio': bienServicio,
    'unidad_medida': unidadMedida,
  };
}

/// Resultado de POST /facturas/calcular (totales antes de emitir).
class Calculo {
  const Calculo({
    this.subtotal = 0,
    this.descuentos = 0,
    this.gravado18 = 0,
    this.gravado16 = 0,
    this.exento = 0,
    this.itbis18 = 0,
    this.itbis16 = 0,
    this.totalItbis = 0,
    this.total = 0,
    this.validaParaEmitir = true,
    this.avisos = const [],
    this.envioDgii,
  });

  final double subtotal;
  final double descuentos;
  final double gravado18;
  final double gravado16;
  final double exento;
  final double itbis18;
  final double itbis16;
  final double totalItbis;
  final double total;
  final bool validaParaEmitir;
  final List<String> avisos;
  final String? envioDgii;

  factory Calculo.fromJson(Map<String, dynamic> j) => Calculo(
    subtotal: aDouble(j['subtotal']),
    descuentos: aDouble(j['descuentos']),
    gravado18: aDouble(j['gravado_18']),
    gravado16: aDouble(j['gravado_16']),
    exento: aDouble(j['exento']),
    itbis18: aDouble(j['itbis_18']),
    itbis16: aDouble(j['itbis_16']),
    totalItbis: aDouble(j['total_itbis']),
    total: aDouble(j['total']),
    validaParaEmitir: j['valida_para_emitir'] != false,
    avisos: (j['avisos'] as List? ?? const [])
        .map((a) => a is Map ? '${a['mensaje'] ?? a['texto'] ?? a.values.join(' ')}' : '$a')
        .toList(),
    envioDgii: j['envio_dgii']?.toString(),
  );
}

/// Respuesta de GET /facturas/{id}/estado.
class RespuestaEstado {
  const RespuestaEstado({this.estado, this.nombre, this.esFinal = false, this.mensaje, this.sugerencia});
  final String? estado;
  final String? nombre;
  final bool esFinal;
  final String? mensaje;
  final String? sugerencia;

  factory RespuestaEstado.fromJson(Map<String, dynamic> j) => RespuestaEstado(
    estado: j['estado_dgii'] as String?,
    nombre: j['nombre_estado'] as String?,
    esFinal: j['es_final'] == true,
    mensaje: j['mensaje_dgii'] as String?,
    sugerencia: j['sugerencia'] as String?,
  );
}
