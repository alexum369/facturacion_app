import '../core/api_client.dart';
import '../models/cliente.dart';
import '../models/pagina.dart';

/// CRUD de clientes (Módulo II).
class ClienteService {
  final _api = ApiClient.instance;

  Future<Pagina<Cliente>> listar({String? buscar, int pagina = 1, int porPagina = 20}) async {
    final r = await _api.get('/clientes', query: {'q': buscar, 'pagina': pagina, 'por_pagina': porPagina});
    return Pagina.desdeJson(r, 'clientes', Cliente.fromJson);
  }

  Future<Cliente> crear(Cliente c) async {
    final datos = c.toJson()..removeWhere((k, v) => v == '');
    final r = await _api.post('/clientes', datos);
    return Cliente.fromJson(r['cliente'] as Map<String, dynamic>);
  }

  Future<Cliente> editar(String id, Cliente c) async {
    final r = await _api.put('/clientes/$id', c.toJson());
    return Cliente.fromJson((r['cliente'] ?? r) as Map<String, dynamic>);
  }

  Future<void> eliminar(String id) => _api.delete('/clientes/$id');
}
