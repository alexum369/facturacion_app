/// Error devuelto por el API (o de red), con un mensaje listo para mostrar.
class ApiException implements Exception {
  ApiException(this.mensaje, {this.codigo, this.status, this.reintentarEn});

  final String mensaje;
  final String? codigo; // p. ej. RATE_LIMIT, VALIDACION
  final int? status; // código HTTP (null si fue un error de red)
  final int? reintentarEn; // segundos a esperar si es 429

  bool get esNoAutorizado => status == 401;
  bool get esLimite => status == 429;
  bool get esSinConexion => status == null;

  @override
  String toString() => mensaje;
}
