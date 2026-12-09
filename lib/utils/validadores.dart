/// Validadores reutilizables para los formularios.
class Validadores {
  Validadores._();

  static String? requerido(String? v, [String campo = 'Este campo']) =>
      (v == null || v.trim().isEmpty) ? '$campo es obligatorio' : null;

  static String? correo(String? v) {
    if (requerido(v, 'El correo') case final e?) return e;
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v!.trim());
    return ok ? null : 'Correo no válido';
  }

  static String? clave(String? v) {
    if (requerido(v, 'La clave') case final e?) return e;
    return v!.length < 6 ? 'Mínimo 6 caracteres' : null;
  }

  /// RNC (9 dígitos) o cédula (11). Vacío se permite si [obligatorio] es false.
  static String? rnc(String? v, {bool obligatorio = false}) {
    final t = (v ?? '').replaceAll('-', '').trim();
    if (t.isEmpty) return obligatorio ? 'El RNC es obligatorio' : null;
    if (!RegExp(r'^\d+$').hasMatch(t)) return 'Solo dígitos';
    return (t.length == 9 || t.length == 11) ? null : 'Debe tener 9 u 11 dígitos';
  }

  static String? numeroPositivo(String? v, [String campo = 'El valor']) {
    if (requerido(v, campo) case final e?) return e;
    final n = double.tryParse(v!.replaceAll(',', ''));
    if (n == null) return 'Número no válido';
    return n <= 0 ? '$campo debe ser mayor que 0' : null;
  }

  static String? numeroNoNegativo(String? v, [String campo = 'El valor']) {
    if (v == null || v.trim().isEmpty) return null;
    final n = double.tryParse(v.replaceAll(',', ''));
    if (n == null) return 'Número no válido';
    return n < 0 ? '$campo no puede ser negativo' : null;
  }

  static String? telefono(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final d = v.replaceAll(RegExp(r'\D'), '');
    return d.length == 10 ? null : 'Teléfono de 10 dígitos (809-555-1234)';
  }

  static String? correoOpcional(String? v) => (v == null || v.trim().isEmpty) ? null : correo(v);
}
