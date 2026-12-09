import '../core/api_client.dart';
import '../models/pagina.dart';
import '../models/producto.dart';

/// CRUD de productos y servicios (Módulo II).
class ProductoService {
  final _api = ApiClient.instance;

  Future<Pagina<Producto>> listar({
    String? buscar,
    String? tipo, // 'producto' | 'servicio'
    int pagina = 1,
    int porPagina = 20,
  }) async {
    final r = await _api.get(
      '/productos',
      query: {'q': buscar, 'tipo': tipo, 'pagina': pagina, 'por_pagina': porPagina},
    );
    return Pagina.desdeJson(r, 'productos', Producto.fromJson);
  }

  Future<Producto> crear(Producto p) async {
    final datos = p.toJson()..removeWhere((k, v) => v == '');
    final r = await _api.post('/productos', datos);
    return Producto.fromJson(r['producto'] as Map<String, dynamic>);
  }

  Future<Producto> editar(String id, Producto p) async {
    final r = await _api.put('/productos/$id', p.toJson());
    return Producto.fromJson((r['producto'] ?? r) as Map<String, dynamic>);
  }

  Future<void> eliminar(String id) => _api.delete('/productos/$id');
}
