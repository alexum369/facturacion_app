import 'package:intl/intl.dart';

/// Formatos de moneda y fecha. En RD el dinero se escribe RD$ 1,234.50 (punto decimal),
/// por eso los números usan el patrón en_US y las fechas español.
class Formatos {
  Formatos._();

  static final _moneda = NumberFormat.currency(locale: 'en_US', symbol: 'RD\$ ', decimalDigits: 2);
  static final _numero = NumberFormat.decimalPattern('en_US');
  static final _fecha = DateFormat('dd/MM/yyyy', 'es');
  static final _fechaHora = DateFormat('dd/MM/yyyy h:mm a', 'es');

  static String dinero(num? v) => _moneda.format(v ?? 0);
  static String numero(num? v) => _numero.format(v ?? 0);

  /// Acepta '2026-11-23' o un ISO con hora.
  static String fecha(String? iso) {
    final d = iso == null ? null : DateTime.tryParse(iso);
    return d == null ? (iso ?? '') : _fecha.format(d.toLocal());
  }

  static String fechaHora(String? iso) {
    final d = iso == null ? null : DateTime.tryParse(iso);
    return d == null ? (iso ?? '') : _fechaHora.format(d.toLocal());
  }

  static double? aNumero(String? t) => t == null ? null : double.tryParse(t.replaceAll(',', '').trim());
}
