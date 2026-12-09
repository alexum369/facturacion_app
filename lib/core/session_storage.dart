import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'cache_local.dart';

/// Guarda la sesión en el almacenamiento seguro del teléfono
/// (Android Keystore). El token NUNCA se escribe en el código.
class SessionStorage {
  SessionStorage._();
  static final instance = SessionStorage._();

  static const _kToken = 'token';
  static const _kUsuario = 'usuario';
  static const _kDebeCambiar = 'debe_cambiar_clave';

  final _storage = const FlutterSecureStorage();

  /// Copia en memoria para no leer el disco en cada llamada.
  String? token;

  Future<void> guardar({
    required String token,
    required Map<String, dynamic> usuario,
    required bool debeCambiarClave,
  }) async {
    this.token = token;
    await _storage.write(key: _kToken, value: token);
    await _storage.write(key: _kUsuario, value: jsonEncode(usuario));
    await _storage.write(key: _kDebeCambiar, value: '$debeCambiarClave');
  }

  Future<void> guardarUsuario(Map<String, dynamic> usuario) =>
      _storage.write(key: _kUsuario, value: jsonEncode(usuario));

  Future<void> marcarClaveCambiada() => _storage.write(key: _kDebeCambiar, value: 'false');

  /// Lee la sesión guardada (null si no hay).
  Future<({String token, Map<String, dynamic> usuario, bool debeCambiar})?> leer() async {
    final t = await _storage.read(key: _kToken);
    final u = await _storage.read(key: _kUsuario);
    if (t == null || u == null) return null;
    token = t;
    final debe = await _storage.read(key: _kDebeCambiar) == 'true';
    return (token: t, usuario: jsonDecode(u) as Map<String, dynamic>, debeCambiar: debe);
  }

  Future<void> borrar() async {
    token = null;
    await _storage.deleteAll();
    await CacheLocal.instance.borrarTodo(); // los datos son de este usuario
  }
}
