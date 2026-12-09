import '../core/api_client.dart';
import '../models/pagina.dart';

/// Punto de una serie (día o mes).
class PuntoSerie {
  const PuntoSerie(this.periodo, this.cantidad, this.total);
  final String periodo;
  final int cantidad;
  final double total;
}

/// Fila con nombre, cantidad y total (por tipo, top clientes, top productos).
class FilaResumen {
  const FilaResumen(this.nombre, this.cantidad, this.total);
  final String nombre;
  final num cantidad;
  final double total;
}

/// Datos del Dashboard (GET /estadisticas).
class Estadisticas {
  const Estadisticas({
    required this.facturas,
    required this.total,
    required this.itbis,
    required this.promedio,
    required this.mayor,
    required this.clientes,
    required this.productos,
    required this.porEstado,
    required this.porTipo,
    required this.porDia,
    required this.porMes,
    required this.topClientes,
    required this.topProductos,
  });

  final int facturas;
  final double total;
  final double itbis;
  final double promedio;
  final double mayor;
  final int clientes;
  final int productos;
  final Map<String, int> porEstado;
  final List<FilaResumen> porTipo;
  final List<PuntoSerie> porDia;
  final List<PuntoSerie> porMes;
  final List<FilaResumen> topClientes;
  final List<FilaResumen> topProductos;

  factory Estadisticas.fromJson(Map<String, dynamic> j) {
    final r = (j['resumen'] as Map?)?.cast<String, dynamic>() ?? const {};
    List<Map<String, dynamic>> lista(String k) =>
        (j[k] as List? ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
    List<PuntoSerie> serie(String k) => [
      for (final p in lista(k)) PuntoSerie('${p['periodo']}', aInt(p['cantidad']), aDouble(p['total'])),
    ];

    return Estadisticas(
      facturas: aInt(r['facturas']),
      total: aDouble(r['total']),
      itbis: aDouble(r['itbis']),
      promedio: aDouble(r['promedio']),
      mayor: aDouble(r['factura_mayor']),
      clientes: aInt(r['clientes']),
      productos: aInt(r['productos']),
      porEstado: {for (final e in ((j['por_estado'] as Map?) ?? const {}).entries) '${e.key}': aInt(e.value)},
      porTipo: [
        for (final t in lista('por_tipo'))
          FilaResumen('${t['tipo_ecf']} · ${t['nombre'] ?? ''}', aInt(t['cantidad']), aDouble(t['total'])),
      ],
      porDia: serie('por_dia'),
      porMes: serie('por_mes'),
      topClientes: [
        for (final c in lista('top_clientes')) FilaResumen('${c['nombre']}', aInt(c['cantidad']), aDouble(c['total'])),
      ],
      topProductos: [
        for (final p in lista('top_productos'))
          FilaResumen('${p['descripcion']}', aDouble(p['cantidad']), aDouble(p['total'])),
      ],
    );
  }
}

class EstadisticasService {
  Future<Estadisticas> obtener({DateTime? desde}) async {
    final r = await ApiClient.instance.get(
      '/estadisticas',
      query: {if (desde != null) 'desde': desde.toIso8601String().substring(0, 10)},
    );
    return Estadisticas.fromJson(r);
  }
}
