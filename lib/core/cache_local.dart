import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Caché offline (extra): guarda la última respuesta de las consultas GET
/// para mostrarlas cuando no hay internet. Se borra al cerrar sesión.
class CacheLocal {
  CacheLocal._();
  static final instance = CacheLocal._();

  static const _prefijo = 'cache:';

  /// Solo se cachean consultas de lectura útiles sin conexión.
  static const _rutas = [
    '/facturas',
    '/clientes',
    '/productos',
    '/estadisticas',
    '/noticias',
    '/videos',
    '/foro',
    '/catalogos',
    '/tasas',
    '/empresa',
    '/borradores',
  ];

  /// true mientras se están mostrando datos guardados (sin conexión).
  final sinConexion = ValueNotifier<bool>(false);

  bool aplica(String ruta) => _rutas.any(ruta.startsWith) && !ruta.endsWith('/estado');

  Future<void> guardar(String clave, String cuerpo) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('$_prefijo$clave', cuerpo);
  }

  Future<String?> leer(String clave) async {
    final p = await SharedPreferences.getInstance();
    return p.getString('$_prefijo$clave');
  }

  Future<void> borrarTodo() async {
    final p = await SharedPreferences.getInstance();
    for (final k in p.getKeys().where((k) => k.startsWith(_prefijo)).toList()) {
      await p.remove(k);
    }
    sinConexion.value = false;
  }
}
