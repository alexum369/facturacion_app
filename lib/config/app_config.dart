/// Configuración global de la app.
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
class AppConfig {
  AppConfig._();

  static const nombreApp = 'eFactura ITLA';

  /// URL base del API del curso.
  static const baseUrl = 'https://factura.ia3x.com/apix';

  /// Matrícula del capitán: se envía en `Authorization` ANTES del login.
  /// Para pruebas se puede cambiar sin tocar el código:
  ///   flutter run --dart-define=MATRICULA=99999999
  static const matricula = String.fromEnvironment('MATRICULA', defaultValue: '20230645');

  /// Tiempo máximo de espera de una llamada.
  static const timeout = Duration(seconds: 40);

  /// Intervalo del polling de /facturas/{id}/estado (el API recomienda ~3 s).
  static const intervaloEstado = Duration(seconds: 3);

  /// Máximo de consultas de estado antes de rendirse (3 s x 40 = 2 min).
  static const maxConsultasEstado = 40;
}
