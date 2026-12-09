import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'api_exception.dart';
import 'cache_local.dart';
import 'session_storage.dart';

/// Cliente HTTP único para todo el API del curso.
///
/// - Header `Authorization`: la matrícula antes del login y el token después
///   (sin "Bearer", como pide el profesor).
/// - Convierte las respuestas `{ok:false, error, codigo}` en [ApiException].
/// - 401 con sesión abierta => avisa a [onSesionExpirada] para volver al login.
/// - 429 => mensaje con los segundos a esperar (no se reintenta en bucle).
///
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
class ApiClient {
  ApiClient._();
  static final instance = ApiClient._();

  final _http = http.Client();

  /// Se ejecuta cuando el token deja de ser válido (lo conecta SessionController).
  void Function()? onSesionExpirada;

  String get _authorization => SessionStorage.instance.token ?? AppConfig.matricula;

  Map<String, String> get _headers => {'Authorization': _authorization, 'Accept': 'application/json'};

  Uri _uri(String ruta, [Map<String, dynamic>? query]) {
    final q = <String, String>{};
    query?.forEach((k, v) {
      if (v != null && '$v'.isNotEmpty) q[k] = '$v';
    });
    return Uri.parse('${AppConfig.baseUrl}$ruta').replace(queryParameters: q.isEmpty ? null : q);
  }

  // ---------------- Métodos JSON ----------------

  /// GET con caché offline: si no hay conexión devuelve la última respuesta guardada.
  Future<Map<String, dynamic>> get(String ruta, {Map<String, dynamic>? query}) async {
    final uri = _uri(ruta, query);
    final cache = CacheLocal.instance;
    if (!cache.aplica(ruta)) return _enviar(() => _http.get(uri, headers: _headers));

    final clave = uri.toString();
    try {
      final res = await _ejecutar(() => _http.get(uri, headers: _headers));
      final json = _decodificar(res);
      if (res.statusCode >= 200 && res.statusCode < 300 && json['ok'] != false) {
        cache.sinConexion.value = false;
        cache.guardar(clave, utf8.decode(res.bodyBytes)).ignore();
        return json;
      }
      throw _error(res, json);
    } on ApiException catch (e) {
      if (!e.esSinConexion) rethrow;
      final guardado = await cache.leer(clave);
      if (guardado == null) rethrow;
      cache.sinConexion.value = true;
      return jsonDecode(guardado) as Map<String, dynamic>;
    }
  }

  Future<Map<String, dynamic>> post(String ruta, [Object? body]) => _enviar(
    () => _http.post(
      _uri(ruta),
      headers: {..._headers, 'Content-Type': 'application/json'},
      body: jsonEncode(body ?? {}),
    ),
  );

  Future<Map<String, dynamic>> put(String ruta, Object body) => _enviar(
    () => _http.put(_uri(ruta), headers: {..._headers, 'Content-Type': 'application/json'}, body: jsonEncode(body)),
  );

  Future<Map<String, dynamic>> delete(String ruta) => _enviar(() => _http.delete(_uri(ruta), headers: _headers));

  /// Sube un archivo como multipart/form-data (foto de perfil, adjuntos, logo).
  Future<Map<String, dynamic>> subirArchivo(
    String ruta, {
    required String campo,
    required String rutaArchivo,
    Map<String, String> campos = const {},
  }) => _enviar(() async {
    final req = http.MultipartRequest('POST', _uri(ruta))
      ..headers.addAll(_headers)
      ..fields.addAll(campos)
      ..files.add(await http.MultipartFile.fromPath(campo, rutaArchivo));
    return http.Response.fromStream(await _http.send(req));
  });

  /// Descarga binaria (PDF) con el header de autorización.
  Future<Uint8List> descargar(String ruta) async {
    final res = await _ejecutar(() => _http.get(_uri(ruta), headers: {..._headers, 'Accept': '*/*'}));
    if (res.statusCode >= 200 && res.statusCode < 300) return res.bodyBytes;
    throw _error(res);
  }

  // ---------------- Internos ----------------

  Future<Map<String, dynamic>> _enviar(Future<http.Response> Function() llamada) async {
    final res = await _ejecutar(llamada);
    final json = _decodificar(res);
    if (res.statusCode >= 200 && res.statusCode < 300 && json['ok'] != false) {
      return json;
    }
    throw _error(res, json);
  }

  /// Ejecuta la llamada traduciendo los errores de red a mensajes claros.
  Future<http.Response> _ejecutar(Future<http.Response> Function() llamada) async {
    try {
      return await llamada().timeout(AppConfig.timeout);
    } on SocketException {
      throw ApiException('Sin conexión a internet. Revise su red e intente de nuevo.');
    } on TimeoutException {
      throw ApiException('El servidor tardó demasiado en responder. Intente de nuevo.');
    } on http.ClientException catch (e) {
      throw ApiException('Error de red: ${e.message}');
    }
  }

  Map<String, dynamic> _decodificar(http.Response res) {
    if (res.body.isEmpty) return {};
    try {
      final d = jsonDecode(utf8.decode(res.bodyBytes));
      return d is Map<String, dynamic> ? d : {'datos': d};
    } catch (_) {
      return {};
    }
  }

  ApiException _error(http.Response res, [Map<String, dynamic>? json]) {
    json ??= _decodificar(res);
    final status = res.statusCode;
    final codigo = json['codigo'] as String?;
    var mensaje = (json['error'] ?? json['mensaje'])?.toString();

    if (status == 401) {
      // Solo es "sesión expirada" si teníamos token; si no, es login fallido.
      if (SessionStorage.instance.token != null) {
        onSesionExpirada?.call();
        mensaje = 'Su sesión expiró. Inicie sesión de nuevo.';
      }
    } else if (status == 429) {
      final seg = (json['reintentar_en'] as num?)?.toInt() ?? int.tryParse(res.headers['retry-after'] ?? '');
      return ApiException(
        mensaje ?? 'Demasiadas solicitudes. Espere ${seg ?? 60} s.',
        codigo: codigo ?? 'RATE_LIMIT',
        status: status,
        reintentarEn: seg,
      );
    } else if (status >= 500 && mensaje == null) {
      mensaje = 'El servidor tuvo un problema ($status). Intente más tarde.';
    }

    return ApiException(mensaje ?? 'Error inesperado ($status).', codigo: codigo, status: status);
  }
}
