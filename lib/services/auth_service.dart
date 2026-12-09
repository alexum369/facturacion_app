import '../core/api_client.dart';
import '../models/usuario.dart';

/// Resultado del login.
class ResultadoLogin {
  ResultadoLogin(this.token, this.usuario, this.debeCambiarClave);
  final String token;
  final Usuario usuario;
  final bool debeCambiarClave;
}

/// Endpoints de cuenta y sesión (Módulo I).
class AuthService {
  final _api = ApiClient.instance;

  /// POST /usuarios (auth: matrícula)
  Future<String> registrar({
    required String correo,
    required String nombre,
    required String apellido,
    required String clave,
  }) async {
    final r = await _api.post('/usuarios', {'correo': correo, 'nombre': nombre, 'apellido': apellido, 'clave': clave});
    return r['mensaje'] ?? 'Usuario creado.';
  }

  /// POST /auth/login (auth: matrícula) -> token de sesión
  Future<ResultadoLogin> login(String correo, String clave) async {
    final r = await _api.post('/auth/login', {'correo': correo, 'clave': clave});
    return ResultadoLogin(
      r['token'] as String,
      Usuario.fromJson(r['usuario'] as Map<String, dynamic>),
      r['debe_cambiar_clave'] == true,
    );
  }

  /// POST /auth/reset (auth: matrícula) -> devuelve la clave temporal
  Future<String> recuperarClave(String correo) async {
    final r = await _api.post('/auth/reset', {'correo': correo});
    return r['clave_temporal'] as String;
  }

  /// POST /auth/cambiar-clave (auth: token)
  Future<String> cambiarClave({String? actual, required String nueva}) async {
    final r = await _api.post('/auth/cambiar-clave', {
      if (actual != null && actual.isNotEmpty) 'actual': actual,
      'nueva': nueva,
    });
    return r['mensaje'] ?? 'Clave actualizada.';
  }

  /// GET /auth/me (auth: token)
  Future<Usuario> yo() async {
    final r = await _api.get('/auth/me');
    return Usuario.fromJson((r['usuario'] ?? r) as Map<String, dynamic>);
  }

  /// POST /auth/logout (auth: token)
  Future<String> logout() async {
    final r = await _api.post('/auth/logout');
    return r['mensaje'] ?? 'Sesión cerrada.';
  }

  /// POST /auth/me/foto (multipart, campo "foto")
  Future<String> subirFoto(String rutaArchivo) async {
    final r = await _api.subirArchivo('/auth/me/foto', campo: 'foto', rutaArchivo: rutaArchivo);
    return r['foto_url'] as String;
  }

  /// DELETE /auth/me/foto
  Future<void> eliminarFoto() => _api.delete('/auth/me/foto');
}
