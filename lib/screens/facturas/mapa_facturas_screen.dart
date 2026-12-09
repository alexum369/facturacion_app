import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../models/factura.dart';
import '../../services/factura_service.dart';
import '../../services/ubicacion_service.dart';
import '../../widgets/comunes.dart';
import 'factura_detalle_screen.dart';
import 'facturas_screen.dart';

/// Mapa con un marcador por cada factura emitida (Módulo IV).
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
class MapaFacturasScreen extends StatefulWidget {
  const MapaFacturasScreen({super.key});

  @override
  State<MapaFacturasScreen> createState() => _MapaFacturasScreenState();
}

class _MapaFacturasScreenState extends State<MapaFacturasScreen> {
  final _servicio = FacturaService();
  final _mapa = MapController();
  List<Factura>? _facturas;
  Object? _error;
  LatLng? _yo;

  static const _santoDomingo = LatLng(18.4861, -69.9312);
  static const _maxPaginas = 5; // hasta 500 facturas, sin abusar del API

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _error = null;
      _facturas = null;
    });
    try {
      final todas = <Factura>[];
      for (var p = 1; p <= _maxPaginas; p++) {
        final pag = await _servicio.listar(pagina: p, porPagina: 100);
        todas.addAll(pag.items);
        if (todas.length >= pag.total || pag.items.isEmpty) break;
      }
      if (!mounted) return;
      setState(() {
        _facturas = todas.where((f) => f.tieneUbicacion).toList();
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _encuadrar());
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
        });
      }
    }
  }

  void _encuadrar() {
    final puntos = [for (final f in _facturas ?? <Factura>[]) LatLng(f.latitud!, f.longitud!)];
    if (puntos.isEmpty) return;
    if (puntos.length == 1) {
      _mapa.move(puntos.first, 15);
      return;
    }
    _mapa.fitCamera(CameraFit.coordinates(coordinates: puntos, padding: const EdgeInsets.all(60), maxZoom: 16));
  }

  Future<void> _miUbicacion() async {
    try {
      final p = await UbicacionService.instance.actual();
      if (!mounted) return;
      setState(() {
        _yo = LatLng(p.latitude, p.longitude);
      });
      _mapa.move(_yo!, 15);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  void _mostrar(Factura f) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TarjetaFactura(
            factura: f,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(context, MaterialPageRoute(builder: (_) => FacturaDetalleScreen(id: f.id)));
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final facturas = _facturas;
    return Scaffold(
      appBar: AppBar(
        title: Text(facturas == null ? 'Mapa de facturas' : 'Mapa (${facturas.length} facturas)'),
        actions: [IconButton(onPressed: _cargar, icon: const Icon(Icons.refresh), tooltip: 'Recargar')],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'encuadrar',
            onPressed: _encuadrar,
            tooltip: 'Ver todas',
            child: const Icon(Icons.zoom_out_map),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'yo',
            onPressed: _miUbicacion,
            tooltip: 'Mi ubicación',
            child: const Icon(Icons.my_location),
          ),
        ],
      ),
      body: _error != null
          ? VistaError(error: _error!, onReintentar: _cargar)
          : Stack(
              children: [
                FlutterMap(
                  mapController: _mapa,
                  options: const MapOptions(initialCenter: _santoDomingo, initialZoom: 11),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'edu.itla.facturacion_app',
                    ),
                    MarkerLayer(
                      markers: [
                        for (final f in facturas ?? <Factura>[])
                          Marker(
                            point: LatLng(f.latitud!, f.longitud!),
                            width: 44,
                            height: 44,
                            alignment: Alignment.topCenter,
                            child: GestureDetector(
                              onTap: () => _mostrar(f),
                              child: Icon(Icons.location_pin, size: 44, color: EstadoDgii.color(f.estado)),
                            ),
                          ),
                        if (_yo != null)
                          Marker(
                            point: _yo!,
                            width: 22,
                            height: 22,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.blue,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 3),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const Positioned(
                  left: 6,
                  bottom: 4,
                  child: Text('© OpenStreetMap', style: TextStyle(fontSize: 11, color: Colors.black54)),
                ),
                if (facturas == null)
                  const Center(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Cargando(texto: 'Cargando facturas…'),
                      ),
                    ),
                  ),
                if (facturas != null && facturas.isEmpty)
                  const Positioned(
                    left: 16,
                    right: 16,
                    top: 16,
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(14),
                        child: Text('No hay facturas con ubicación todavía.'),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
