/// Página de resultados de un listado paginado del API.
class Pagina<T> {
  const Pagina({required this.items, required this.total, required this.pagina});

  final List<T> items;
  final int total;
  final int pagina;

  factory Pagina.desdeJson(Map<String, dynamic> json, String clave, T Function(Map<String, dynamic>) convertir) {
    final lista = (json[clave] as List? ?? const []).cast<Map<String, dynamic>>().map(convertir).toList();
    return Pagina(
      items: lista,
      total: (json['total'] as num?)?.toInt() ?? lista.length,
      pagina: (json['pagina'] as num?)?.toInt() ?? 1,
    );
  }
}

/// Convierte cualquier valor numérico del JSON (int, double o String) a double.
double aDouble(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;

/// Igual que [aDouble] pero devuelve null si no hay valor.
double? aDoubleONull(Object? v) => v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));

int aInt(Object? v, [int porDefecto = 0]) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? porDefecto;
