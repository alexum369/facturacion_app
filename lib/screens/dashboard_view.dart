import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/factura.dart';
import '../services/estadisticas_service.dart';
import '../utils/formatos.dart';
import '../widgets/comunes.dart';
import 'facturas/facturas_screen.dart';
import 'facturas/nueva_factura_screen.dart';

/// Dashboard (Módulo V): resumen (total, ITBIS, cantidad) y gráficos.
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => DashboardViewState();
}

class DashboardViewState extends State<DashboardView> {
  final _servicio = EstadisticasService();
  Estadisticas? _datos;
  Object? _error;
  int _dias = 30; // 7, 30 o 365 (12 meses)

  @override
  void initState() {
    super.initState();
    recargar();
  }

  Future<void> recargar() async {
    setState(() {
      _error = null;
    });
    try {
      final d = await _servicio.obtener(desde: DateTime.now().subtract(Duration(days: _dias - 1)));
      if (mounted) {
        setState(() {
          _datos = d;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
        });
      }
    }
  }

  Future<void> _ir(Widget pantalla) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
    recargar(); // al volver, refresca los números
  }

  @override
  Widget build(BuildContext context) {
    final d = _datos;
    if (d == null && _error != null) return VistaError(error: _error!, onReintentar: recargar);
    if (d == null) return const Cargando(texto: 'Cargando resumen…');

    final serie = _dias > 31 ? d.porMes : d.porDia.skip((d.porDia.length - _dias).clamp(0, d.porDia.length)).toList();
    return RefreshIndicator(
      onRefresh: recargar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 7, label: Text('7 días')),
              ButtonSegment(value: 30, label: Text('30 días')),
              ButtonSegment(value: 365, label: Text('12 meses')),
            ],
            selected: {_dias},
            showSelectedIcon: false,
            onSelectionChanged: (s) {
              setState(() {
                _dias = s.first;
              });
              recargar();
            },
          ),
          const SizedBox(height: 12),
          _Tile(
            etiqueta: 'Total facturado',
            valor: Formatos.dinero(d.total),
            icono: Icons.payments_outlined,
            grande: true,
          ),
          Row(
            children: [
              Expanded(
                child: _Tile(etiqueta: 'ITBIS', valor: Formatos.dinero(d.itbis), icono: Icons.account_balance_outlined),
              ),
              Expanded(
                child: _Tile(etiqueta: 'Facturas', valor: '${d.facturas}', icono: Icons.receipt_long_outlined),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _Tile(etiqueta: 'Promedio', valor: Formatos.dinero(d.promedio), icono: Icons.functions),
              ),
              Expanded(
                child: _Tile(etiqueta: 'Mayor', valor: Formatos.dinero(d.mayor), icono: Icons.trending_up),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _ir(const NuevaFacturaScreen()),
                  icon: const Icon(Icons.add_card),
                  label: const Text('Nueva factura'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _ir(const FacturasScreen()),
                  icon: const Icon(Icons.receipt_long),
                  label: const Text('Mis facturas'),
                ),
              ),
            ],
          ),
          _Seccion(_dias > 31 ? 'Total facturado por mes' : 'Total facturado por día'),
          _GraficoBarras(serie: serie, mensual: _dias > 31),
          if (d.porEstado.values.any((v) => v > 0)) ...[
            const _Seccion('Facturas por estado DGII'),
            _PorEstado(d.porEstado),
          ],
          if (d.porTipo.isNotEmpty) ...[const _Seccion('Por tipo de comprobante'), _BarrasHorizontales(d.porTipo)],
          if (d.topClientes.isNotEmpty) ...[const _Seccion('Mejores clientes'), _BarrasHorizontales(d.topClientes)],
          if (d.topProductos.isNotEmpty) ...[
            const _Seccion('Productos más vendidos'),
            _BarrasHorizontales(d.topProductos),
          ],
        ],
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Text(texto, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
  );
}

/// Tarjeta con un número destacado.
class _Tile extends StatelessWidget {
  const _Tile({required this.etiqueta, required this.valor, required this.icono, this.grande = false});
  final String etiqueta;
  final String valor;
  final IconData icono;
  final bool grande;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icono, color: t.colorScheme.primary, size: grande ? 32 : 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(etiqueta, style: t.textTheme.bodySmall),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      valor,
                      style: (grande ? t.textTheme.headlineSmall : t.textTheme.titleMedium)?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Barras verticales de una sola serie (total por día o por mes) con tooltip al tocar.
class _GraficoBarras extends StatelessWidget {
  const _GraficoBarras({required this.serie, required this.mensual});
  final List<PuntoSerie> serie;
  final bool mensual;

  String _etiqueta(String periodo, {bool larga = false}) {
    final d = DateTime.tryParse(mensual ? '$periodo-01' : periodo);
    if (d == null) return periodo;
    if (mensual) return DateFormat(larga ? 'MMMM yyyy' : 'MMM', 'es').format(d);
    return DateFormat(larga ? "EEEE d 'de' MMMM" : 'd/M', 'es').format(d);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final color = t.colorScheme.primary;
    final maximo = serie.fold<double>(0, (m, p) => p.total > m ? p.total : m);
    if (serie.isEmpty || maximo == 0) {
      return const Card(
        child: Padding(padding: EdgeInsets.all(24), child: Text('Sin ventas en este período.')),
      );
    }
    // Muestra como mucho ~7 etiquetas en el eje X para que no se encimen.
    final paso = (serie.length / 7).ceil();
    final ancho = serie.length > 20 ? 6.0 : 14.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
        child: SizedBox(
          height: 220,
          child: BarChart(
            BarChartData(
              maxY: maximo * 1.15,
              alignment: BarChartAlignment.spaceAround,
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) =>
                    FlLine(color: t.colorScheme.outlineVariant.withValues(alpha: 0.5), strokeWidth: 1),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    getTitlesWidget: (v, meta) => SideTitleWidget(
                      meta: meta,
                      child: Text(NumberFormat.compact(locale: 'es').format(v), style: t.textTheme.labelSmall),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 26,
                    getTitlesWidget: (v, meta) {
                      final i = v.toInt();
                      if (i < 0 || i >= serie.length || i % paso != 0) return const SizedBox.shrink();
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(_etiqueta(serie[i].periodo), style: t.textTheme.labelSmall),
                      );
                    },
                  ),
                ),
              ),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => t.colorScheme.inverseSurface,
                  getTooltipItem: (g, _, _, _) {
                    final p = serie[g.x];
                    return BarTooltipItem(
                      '${_etiqueta(p.periodo, larga: true)}\n',
                      TextStyle(color: t.colorScheme.onInverseSurface, fontSize: 12),
                      children: [
                        TextSpan(
                          text: '${Formatos.dinero(p.total)}\n${p.cantidad} factura${p.cantidad == 1 ? '' : 's'}',
                          style: TextStyle(color: t.colorScheme.onInverseSurface, fontWeight: FontWeight.bold),
                        ),
                      ],
                    );
                  },
                ),
              ),
              barGroups: [
                for (var i = 0; i < serie.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: serie[i].total,
                        color: color,
                        width: ancho,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Estados DGII: icono + nombre + cantidad (nunca solo color) y una barra proporcional.
class _PorEstado extends StatelessWidget {
  const _PorEstado(this.datos);
  final Map<String, int> datos;

  @override
  Widget build(BuildContext context) {
    final total = datos.values.fold<int>(0, (a, b) => a + b);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            for (final e in datos.entries.where((e) => e.value > 0))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(EstadoDgii.icono(e.key), color: EstadoDgii.color(e.key), size: 20),
                    const SizedBox(width: 8),
                    SizedBox(width: 150, child: Text(EstadoDgii.nombre(e.key))),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: e.value / total,
                          minHeight: 8,
                          color: EstadoDgii.color(e.key),
                          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ),
                    SizedBox(width: 36, child: Text('${e.value}', textAlign: TextAlign.right)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Barras horizontales con nombre y monto escritos (top clientes, productos, tipos).
class _BarrasHorizontales extends StatelessWidget {
  const _BarrasHorizontales(this.filas);
  final List<FilaResumen> filas;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final maximo = filas.fold<double>(0, (m, f) => f.total > m ? f.total : m);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            for (final f in filas)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(f.nombre, maxLines: 1, overflow: TextOverflow.ellipsis)),
                        Text(Formatos.dinero(f.total), style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: maximo == 0 ? 0 : f.total / maximo,
                        minHeight: 8,
                        color: t.colorScheme.primary,
                        backgroundColor: t.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                    Text(
                      '${Formatos.numero(f.cantidad)} ${f.cantidad == 1 ? 'vez' : 'veces'}',
                      style: t.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
