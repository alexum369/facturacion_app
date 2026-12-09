import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../core/session_storage.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';

enum EstadoSesion { cargando, sinSesion, conSesion }

/// Estado global de la sesión (Provider).
/// Decide qué pantalla raíz se muestra: login, cambio de clave obligatorio o home.
class SessionController extends ChangeNotifier {
  SessionController({AuthService? auth}) : _auth = auth ?? AuthService() {
    // Si el API responde 401 con token, volvemos al login.
    ApiClient.instance.onSesionExpirada = _expirar;
  }

  final AuthService _auth;
  final _storage = SessionStorage.instance;

  /// Para cerrar todas las pantallas abiertas cuando la sesión expira.
  final navigatorKey = GlobalKey<NavigatorState>();
  final messengerKey = GlobalKey<ScaffoldMessengerState>();

  EstadoSesion estado = EstadoSesion.cargando;
  Usuario? usuario;
  bool debeCambiarClave = false;

  /// Restaura la sesión guardada al abrir la app.
  Future<void> iniciar() async {
    final guardada = await _storage.leer();
    if (guardada == null) {
      estado = EstadoSesion.sinSesion;
    } else {
      usuario = Usuario.fromJson(guardada.usuario);
      debeCambiarClave = guardada.debeCambiar;
      estado = EstadoSesion.conSesion;
      _refrescarUsuario(); // valida el token en segundo plano (401 => login)
    }
    notifyListeners();
  }

  Future<void> login(String correo, String clave) async {
    final r = await _auth.login(correo, clave);
    await _storage.guardar(token: r.token, usuario: r.usuario.toJson(), debeCambiarClave: r.debeCambiarClave);
    usuario = r.usuario;
    debeCambiarClave = r.debeCambiarClave;
    estado = EstadoSesion.conSesion;
    notifyListeners();
  }

  Future<String> cambiarClave({String? actual, required String nueva}) async {
    final msg = await _auth.cambiarClave(actual: actual, nueva: nueva);
    if (debeCambiarClave) {
      debeCambiarClave = false;
      await _storage.marcarClaveCambiada();
      notifyListeners();
    }
    return msg;
  }

  Future<String> logout() async {
    var msg = 'Sesión cerrada.';
    try {
      msg = await _auth.logout();
    } on ApiException {
      // Aunque falle el servidor, cerramos la sesión local.
    }
    await _cerrarLocal();
    return msg;
  }

  Future<void> actualizarFoto(String? url) async {
    if (usuario == null) return;
    usuario = usuario!.copyWith(fotoUrl: url, borrarFoto: url == null);
    await _storage.guardarUsuario(usuario!.toJson());
    notifyListeners();
  }

  Future<void> _refrescarUsuario() async {
    try {
      usuario = await _auth.yo();
      await _storage.guardarUsuario(usuario!.toJson());
      notifyListeners();
    } on ApiException {
      // 401 ya lo maneja _expirar; otros errores (sin red) se ignoran.
    }
  }

  void _expirar() {
    if (estado != EstadoSesion.conSesion) return;
    _cerrarLocal();
    messengerKey.currentState?.showSnackBar(const SnackBar(content: Text('Su sesión expiró. Inicie sesión de nuevo.')));
  }

  Future<void> _cerrarLocal() async {
    await _storage.borrar();
    usuario = null;
    debeCambiarClave = false;
    estado = EstadoSesion.sinSesion;
    // Cierra todas las pantallas apiladas y deja solo la raíz (login).
    navigatorKey.currentState?.popUntil((r) => r.isFirst);
    notifyListeners();
  }
}
