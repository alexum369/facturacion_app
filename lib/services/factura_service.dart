import 'dart:typed_data';

import '../core/api_client.dart';
import '../models/factura.dart';
import '../models/pagina.dart';

/// Facturas: calcular, emitir, consultar estado, listar, PDF, compartir,
/// adjuntos, notas de crédito/débito y verificación por QR.
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
class FacturaService {
  final _api = ApiClient.instance;

  Future<Calculo> calcular({
    required String tipoEcf,
    required List<LineaNueva> lineas,
    String? clienteId,
    String? rncReceptor,
  }) async {
    final r = await _api.post('/facturas/calcular', {
      // /calcular solo conoce 31 y 32; 44/45 se calculan como 31.
      'tipo_ecf': tipoEcf == '32' ? '32' : '31',
      'cliente_id': ?clienteId,
      'rnc_receptor': ?rncReceptor,
      'items': [for (final l in lineas) l.toJson(exento: tipoEcf == '44')],
    });
    return Calculo.fromJson(r['calculo'] as Map<String, dynamic>);
  }

  /// POST /facturas. [uid] evita duplicados si el usuario reintenta.
  Future<Factura> emitir({
    required String tipoEcf,
    required List<LineaNueva> lineas,
    required double latitud,
    required double longitud,
    required String uid,
    String? clienteId,
    String? rncReceptor,
    String? razonSocial,
    String? direccion,
    int tipoPago = 1,
    int formaPago = 1,
    String? notas,
  }) async {
    final r = await _api.post('/facturas', {
      'tipo_ecf': tipoEcf,
      'cliente_id': ?clienteId,
      'rnc_receptor': ?rncReceptor,
      'razon_social_receptor': ?razonSocial,
      'direccion_receptor': ?direccion,
      'items': [for (final l in lineas) l.toJson(exento: tipoEcf == '44')],
      'latitud': latitud,
      'longitud': longitud,
      'tipo_pago': tipoPago,
      'forma_pago': formaPago,
      if ((notas ?? '').isNotEmpty) 'notas': notas,
      'uid': uid,
    });
    return Factura.fromJson(r['factura'] as Map<String, dynamic>);
  }

  Future<RespuestaEstado> estado(String id) async => RespuestaEstado.fromJson(await _api.get('/facturas/$id/estado'));

  Future<Pagina<Factura>> listar({String? tipoEcf, int pagina = 1, int porPagina = 20}) async {
    final r = await _api.get('/facturas', query: {'tipo_ecf': tipoEcf, 'pagina': pagina, 'por_pagina': porPagina});
    return Pagina.desdeJson(r, 'facturas', Factura.fromJson);
  }

  Future<Factura> obtener(String id) async {
    final r = await _api.get('/facturas/$id');
    return Factura.fromJson(r['factura'] as Map<String, dynamic>);
  }

  Future<Uint8List> pdf(String id) => _api.descargar('/facturas/$id/pdf');

  /// Link público temporal: {url, whatsapp_url, mailto_url}.
  Future<Map<String, dynamic>> compartir(String id, {int horas = 72}) =>
      _api.post('/facturas/$id/compartir', {'horas': horas});

  Future<List<Factura>> cercanas({
    required double latitud,
    required double longitud,
    double km = 500,
    int limite = 100,
  }) async {
    final r = await _api.get(
      '/facturas/cercanas',
      query: {'latitud': latitud, 'longitud': longitud, 'km': km, 'limite': limite},
    );
    return (r['facturas'] as List? ?? const []).cast<Map<String, dynamic>>().map(Factura.fromJson).toList();
  }

  // ---------- Adjuntos (foto / firma) ----------

  Future<Adjunto> adjuntar(String id, String rutaArchivo, {String categoria = 'foto', String? descripcion}) async {
    final r = await _api.subirArchivo(
      '/facturas/$id/adjuntos',
      campo: 'archivo',
      rutaArchivo: rutaArchivo,
      campos: {'categoria': categoria, 'descripcion': ?descripcion},
    );
    return Adjunto.fromJson(r['adjunto'] as Map<String, dynamic>);
  }

  Future<void> eliminarAdjunto(String id, String adjuntoId) => _api.delete('/facturas/$id/adjuntos/$adjuntoId');

  // ---------- Notas de crédito (34) y débito (33) ----------

  Future<Factura> notaCredito(
    String id, {
    required int codigo,
    required String motivo,
    required double latitud,
    required double longitud,
    List<LineaNueva>? lineas,
  }) async {
    final r = await _api.post('/facturas/$id/nota-credito', {
      'codigo_modificacion': codigo,
      'motivo': motivo,
      'latitud': latitud,
      'longitud': longitud,
      if (lineas != null && lineas.isNotEmpty) 'items': [for (final l in lineas) l.toJson()],
    });
    return Factura.fromJson(r['nota'] as Map<String, dynamic>);
  }

  Future<Factura> notaDebito(
    String id, {
    required String motivo,
    required double latitud,
    required double longitud,
    required List<LineaNueva> lineas,
  }) async {
    final r = await _api.post('/facturas/$id/nota-debito', {
      'motivo': motivo,
      'latitud': latitud,
      'longitud': longitud,
      'items': [for (final l in lineas) l.toJson()],
    });
    return Factura.fromJson(r['nota'] as Map<String, dynamic>);
  }

  // ---------- Verificar (QR) ----------

  Future<Map<String, dynamic>> verificar({String? qr, String? ncf}) =>
      _api.get('/facturas/verificar', query: {'qr': qr, 'ncf': ncf});
}
