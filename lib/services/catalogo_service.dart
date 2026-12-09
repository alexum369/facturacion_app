import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../models/catalogo.dart';

/// Catálogos (dropdowns) y consulta de RNC en la DGII.
class CatalogoService {
  CatalogoService._();
  static final instance = CatalogoService._();

  final _api = ApiClient.instance;

  /// Caché en memoria: los catálogos casi nunca cambian.
  final _cache = <String, List<OpcionCatalogo>>{};

  Future<List<OpcionCatalogo>> catalogo(String nombre) async {
    if (_cache[nombre] case final c?) return c;
    final r = await _api.get('/catalogos/$nombre');
    final lista = (r['items'] as List).cast<Map<String, dynamic>>().map(OpcionCatalogo.fromJson).toList();
    return _cache[nombre] = lista;
  }

  /// GET /rnc/{rnc}: consulta en línea en la DGII. Null si no existe.
  Future<Contribuyente?> consultarRnc(String rnc) async {
    try {
      final r = await _api.get('/rnc/${rnc.replaceAll('-', '').trim()}');
      return Contribuyente.fromJson(r['contribuyente'] as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }
}
