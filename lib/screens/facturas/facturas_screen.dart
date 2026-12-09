import 'package:flutter/material.dart';

import '../../models/factura.dart';
import '../../services/factura_service.dart';
import '../../utils/formatos.dart';
import '../../widgets/lista_paginada.dart';
import 'factura_detalle_screen.dart';
import 'mapa_facturas_screen.dart';
import 'nueva_factura_screen.dart';

/// Mis facturas: listado paginado con filtro por tipo (Módulo IV).
class FacturasScreen extends StatefulWidget {
  const FacturasScreen({super.key});

  @override
  State<FacturasScreen> createState() => _FacturasScreenState();
}

class _FacturasScreenState extends State<FacturasScreen> {
  final _servicio = FacturaService();
  final _lista = GlobalKey<ListaPaginadaState<Factura>>();
  String? _tipo;

  static const _filtros = {null: 'Todas', '31': '31', '32': '32', '34': 'NC 34', '33': 'ND 33', '44': '44', '45': '45'};

  Future<void> _abrir(Widget pantalla) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
    _lista.currentState?.recargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis facturas'),
        actions: [
          IconButton(
            tooltip: 'Ver en el mapa',
            icon: const Icon(Icons.map_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MapaFacturasScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrir(const NuevaFacturaScreen()),
        icon: const Icon(Icons.add),
        label: const Text('Nueva'),
      ),
      body: ListaPaginada<Factura>(
        key: _lista,
        conBusqueda: false,
        iconoVacio: Icons.receipt_long_outlined,
        textoVacio: 'Aún no ha emitido facturas.',
        encabezado: SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              for (final e in _filtros.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(e.value),
                    selected: _tipo == e.key,
                    onSelected: (_) {
                      setState(() {
                        _tipo = e.key;
                      });
                      _lista.currentState?.recargar();
                    },
                  ),
                ),
            ],
          ),
        ),
        cargar: (pagina, _) => _servicio.listar(tipoEcf: _tipo, pagina: pagina),
        itemBuilder: (context, f, _) => TarjetaFactura(
          factura: f,
          onTap: () => _abrir(FacturaDetalleScreen(id: f.id)),
        ),
      ),
    );
  }
}

/// Tarjeta resumida de una factura (se reutiliza en el mapa y el dashboard).
class TarjetaFactura extends StatelessWidget {
  const TarjetaFactura({super.key, required this.factura, this.onTap});
  final Factura factura;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final f = factura;
    final color = EstadoDgii.color(f.estado);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Text(
            f.tipoEcf,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(f.ncf, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${f.receptorTexto}\n${Formatos.fecha(f.fechaEmision ?? f.creado)}'
          '${f.distanciaKm != null ? ' · ${f.distanciaKm!.toStringAsFixed(1)} km' : ''}',
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(Formatos.dinero(f.total), style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(EstadoDgii.icono(f.estado), size: 14, color: color),
                const SizedBox(width: 3),
                Text(
                  f.anulada ? 'Anulada' : EstadoDgii.nombre(f.estado).split(' ').first,
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
