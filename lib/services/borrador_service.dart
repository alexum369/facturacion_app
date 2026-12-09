import 'dart:typed_data';

import '../core/api_client.dart';
import '../models/cliente.dart';
import '../models/factura.dart';
import '../models/pagina.dart';
import '../models/producto.dart';

/// Borrador / proforma guardado en el servidor (extra).
class Borrador {
  const Borrador({
    required this.id,
    this.nombre,
    this.tipoEcf,
    this.clienteId,
    this.rnc,
    this.razonSocial,
    this.items = const [],
    this.total,
    this.completo = false,
    this.errorCalculo,
    this.actualizado,
    this.notas,
    this.formaPago,
    this.tipoPago,
  });

  final String id;
  final String? nombre;
  final String? tipoEcf;
  final String? clienteId;
  final String? rnc;
  final String? razonSocial;
  final List<Map<String, dynamic>> items;
  final double? total;
  final bool completo;
  final String? errorCalculo;
  final String? actualizado;
  final String? notas;
  final int? formaPago;
  final int? tipoPago;

  String get titulo => (nombre ?? '').isNotEmpty ? nombre! : (razonSocial ?? 'Borrador sin nombre');

  Cliente? get cliente => clienteId == null && (rnc ?? '').isEmpty
      ? null
      : Cliente(id: clienteId, nombre: razonSocial ?? 'Cliente', rnc: rnc);

  List<LineaNueva> get lineas => [
    for (final i in items)
      LineaNueva(
        producto: i['producto_id'] == null
            ? null
            : Producto(
                id: '${i['producto_id']}',
                nombre: '${i['descripcion'] ?? ''}',
                precio: aDouble(i['precio_unitario']),
              ),
        descripcion: '${i['descripcion'] ?? ''}',
        precio: aDouble(i['precio_unitario']),
        cantidad: aDouble(i['cantidad']) == 0 ? 1 : aDouble(i['cantidad']),
        tasaItbis: aInt(i['tasa_itbis'], 18),
        descuento: aDouble(i['descuento']),
        bienServicio: aInt(i['bien_servicio'], 1),
        unidadMedida: aInt(i['unidad_medida'], 47),
      ),
  ];

  factory Borrador.fromJson(Map<String, dynamic> j) => Borrador(
    id: '${j['id']}',
    nombre: j['nombre'] as String?,
    tipoEcf: j['tipo_ecf']?.toString(),
    clienteId: j['cliente_id']?.toString(),
    rnc: j['rnc_receptor'] as String?,
    razonSocial: j['razon_social_receptor'] as String?,
    items: (j['items'] as List? ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList(),
    total: aDoubleONull(j['total'] ?? (j['calculo'] as Map?)?['total']),
    completo: j['completo'] == true,
    errorCalculo: j['error_calculo'] as String?,
    actualizado: (j['actualizado'] ?? j['creado']) as String?,
    notas: j['notas'] as String?,
    formaPago: (j['forma_pago'] as num?)?.toInt(),
    tipoPago: (j['tipo_pago'] as num?)?.toInt(),
  );
}

class BorradorService {
  final _api = ApiClient.instance;

  Future<Pagina<Borrador>> listar({int pagina = 1}) async {
    final r = await _api.get('/borradores', query: {'pagina': pagina, 'por_pagina': 20});
    return Pagina.desdeJson(r, 'borradores', Borrador.fromJson);
  }

  /// Crea (id null) o actualiza un borrador. Solo 31/32 se guardan como borrador.
  Future<Borrador> guardar({
    String? id,
    required String nombre,
    required String tipoEcf,
    required List<LineaNueva> lineas,
    Cliente? cliente,
    int? formaPago,
    int? tipoPago,
    String? notas,
  }) async {
    final datos = {
      'nombre': nombre,
      'tipo_ecf': tipoEcf,
      'cliente_id': ?cliente?.id,
      'rnc_receptor': ?cliente?.rnc,
      'razon_social_receptor': ?cliente?.nombre,
      'items': [for (final l in lineas) l.toJson()],
      'forma_pago': ?formaPago,
      'tipo_pago': ?tipoPago,
      'notas': notas ?? '',
    };
    final r = id == null ? await _api.post('/borradores', datos) : await _api.put('/borradores/$id', datos);
    final b = r['borrador'];
    return b is Map<String, dynamic> ? Borrador.fromJson(b) : Borrador(id: id ?? '', nombre: nombre);
  }

  Future<void> eliminar(String id) => _api.delete('/borradores/$id');

  Future<Factura> emitir(String id, {required double latitud, required double longitud}) async {
    final r = await _api.post('/borradores/$id/emitir', {'latitud': latitud, 'longitud': longitud});
    return Factura.fromJson(r['factura'] as Map<String, dynamic>);
  }

  Future<Uint8List> pdf(String id) => _api.descargar('/borradores/$id/pdf');
}
