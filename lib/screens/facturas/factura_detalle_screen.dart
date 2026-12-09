import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/factura.dart';
import '../../services/factura_service.dart';
import '../../utils/formatos.dart';
import '../../widgets/comunes.dart';
import '../../widgets/firma_pad.dart';
import 'estado_emision_screen.dart';
import 'nota_screen.dart';
import 'pdf_screen.dart';

/// Detalle de una factura: estado, items, totales, ubicación, PDF, compartir,
/// adjuntos (foto/firma) y notas de crédito/débito (Módulos IV y VI).
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
class FacturaDetalleScreen extends StatefulWidget {
  const FacturaDetalleScreen({super.key, required this.id});
  final String id;

  @override
  State<FacturaDetalleScreen> createState() => _FacturaDetalleScreenState();
}

class _FacturaDetalleScreenState extends State<FacturaDetalleScreen> {
  final _servicio = FacturaService();
  Factura? _f;
  Object? _error;
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _error = null;
    });
    try {
      final f = await _servicio.obtener(widget.id);
      if (mounted) {
        setState(() {
          _f = f;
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

  /// Ejecuta una acción mostrando el indicador y los errores.
  Future<void> _accion(Future<void> Function() fn) async {
    setState(() {
      _ocupado = true;
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) {
        setState(() {
          _ocupado = false;
        });
      }
    }
  }

  void _verPdf() {
    final f = _f!;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PdfScreen(titulo: f.ncf, nombreArchivo: '${f.ncf}.pdf', cargar: () => _servicio.pdf(f.id)),
      ),
    );
  }

  Future<void> _abrirUrl(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) mostrarError(context, 'No se pudo abrir: $url');
  }

  Future<void> _compartir() => _accion(() async {
    final r = await _servicio.compartir(_f!.id);
    if (!mounted) return;
    final url = '${r['url']}';
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('Link público del PDF (válido 72 horas)'),
            ),
            ListTile(
              leading: const Icon(Icons.chat, color: Color(0xFF25D366)),
              title: const Text('Enviar por WhatsApp'),
              onTap: () {
                Navigator.pop(ctx);
                _abrirUrl('${r['whatsapp_url']}');
              },
            ),
            ListTile(
              leading: const Icon(Icons.email_outlined),
              title: const Text('Enviar por correo'),
              onTap: () {
                Navigator.pop(ctx);
                _abrirUrl('${r['mailto_url']}');
              },
            ),
            ListTile(
              leading: const Icon(Icons.share),
              title: const Text('Otras apps'),
              onTap: () {
                Navigator.pop(ctx);
                SharePlus.instance.share(ShareParams(text: 'Factura ${_f!.ncf}: $url', subject: 'Factura ${_f!.ncf}'));
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copiar link'),
              subtitle: Text(url, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () {
                Clipboard.setData(ClipboardData(text: url));
                Navigator.pop(ctx);
                mostrarMensaje(context, 'Link copiado');
              },
            ),
          ],
        ),
      ),
    );
  });

  Future<void> _adjuntar() async {
    if (_f!.adjuntos.length >= 5) {
      mostrarError(context, 'La factura ya tiene 5 adjuntos (máximo).');
      return;
    }
    final opcion = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.draw_outlined),
              title: const Text('Firma del cliente (dibujar)'),
              onTap: () => Navigator.pop(ctx, 'firma'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tomar foto (recibo, entrega…)'),
              onTap: () => Navigator.pop(ctx, 'camara'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(ctx, 'galeria'),
            ),
          ],
        ),
      ),
    );
    if (opcion == null || !mounted) return;

    String? ruta;
    var categoria = 'foto';
    if (opcion == 'firma') {
      ruta = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const FirmaScreen()));
      categoria = 'firma';
    } else {
      final x = await ImagePicker().pickImage(
        source: opcion == 'camara' ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      ruta = x?.path;
    }
    if (ruta == null) return;
    await _accion(() async {
      await _servicio.adjuntar(
        _f!.id,
        ruta!,
        categoria: categoria,
        descripcion: categoria == 'firma' ? 'Firma del cliente' : 'Foto adjunta',
      );
      if (mounted) mostrarMensaje(context, 'Adjunto guardado');
      await _cargar();
    });
  }

  Future<void> _eliminarAdjunto(Adjunto a) async {
    final ok = await confirmar(
      context,
      titulo: 'Eliminar adjunto',
      mensaje: '¿Eliminar este adjunto?',
      aceptar: 'Eliminar',
      peligroso: true,
    );
    if (!ok) return;
    await _accion(() async {
      await _servicio.eliminarAdjunto(_f!.id, a.id);
      await _cargar();
    });
  }

  Future<void> _nota(bool credito) async {
    final nota = await Navigator.push<Factura>(
      context,
      MaterialPageRoute(
        builder: (_) => NotaScreen(factura: _f!, credito: credito),
      ),
    );
    if (nota == null || !mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => EstadoEmisionScreen(factura: nota)));
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final f = _f;
    return Scaffold(
      appBar: AppBar(
        title: Text(f?.ncf ?? 'Factura'),
        actions: [
          if (f != null)
            PopupMenuButton<String>(
              onSelected: (v) => switch (v) {
                'nc' => _nota(true),
                'nd' => _nota(false),
                'qr' => _abrirUrl(f.qrUrl!),
                _ => _cargar(),
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'refrescar', child: Text('Actualizar estado')),
                if (f.admiteNotas) ...[
                  const PopupMenuItem(value: 'nc', child: Text('Nota de crédito (34)')),
                  const PopupMenuItem(value: 'nd', child: Text('Nota de débito (33)')),
                ],
                if ((f.qrUrl ?? '').isNotEmpty)
                  const PopupMenuItem(value: 'qr', child: Text('Consultar timbre en DGII')),
              ],
            ),
        ],
        bottom: _ocupado
            ? const PreferredSize(preferredSize: Size.fromHeight(3), child: LinearProgressIndicator())
            : null,
      ),
      body: _error != null
          ? VistaError(error: _error!, onReintentar: _cargar)
          : f == null
          ? const Cargando()
          : RefreshIndicator(
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  _Encabezado(f),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _verPdf,
                          icon: const Icon(Icons.picture_as_pdf),
                          label: const Text('Ver PDF'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                          onPressed: _ocupado ? null : _compartir,
                          icon: const Icon(Icons.share),
                          label: const Text('Compartir'),
                        ),
                      ),
                    ],
                  ),
                  _Seccion('Detalle (${f.items.length} líneas)'),
                  Card(
                    child: Column(
                      children: [
                        for (final it in f.items)
                          ListTile(
                            dense: true,
                            title: Text(it.descripcion),
                            subtitle: Text(
                              '${Formatos.numero(it.cantidad)} × ${Formatos.dinero(it.precioUnitario)}'
                              '${it.descuento > 0 ? ' − ${Formatos.dinero(it.descuento)}' : ''}'
                              ' · ITBIS ${it.tasaItbis}%',
                            ),
                            trailing: Text(
                              Formatos.dinero(it.subtotal),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              _Fila('Subtotal', Formatos.dinero(f.subtotal)),
                              _Fila('ITBIS', Formatos.dinero(f.totalItbis)),
                              _Fila('TOTAL', Formatos.dinero(f.total), fuerte: true),
                              if (f.saldo != null && f.saldo != f.total)
                                _Fila('Saldo (tras notas)', Formatos.dinero(f.saldo)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (f.notas.isNotEmpty) ...[
                    const _Seccion('Notas relacionadas'),
                    Card(
                      child: Column(
                        children: [
                          for (final n in f.notas)
                            ListTile(
                              leading: Icon(EstadoDgii.icono(n.estado), color: EstadoDgii.color(n.estado)),
                              title: Text('${n.tipoEcf == '34' ? 'Nota de crédito' : 'Nota de débito'} ${n.ncf}'),
                              trailing: Text(Formatos.dinero(n.total)),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => FacturaDetalleScreen(id: n.id)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  Row(
                    children: [
                      Expanded(child: _Seccion('Adjuntos (${f.adjuntos.length}/5)')),
                      TextButton.icon(
                        onPressed: _ocupado ? null : _adjuntar,
                        icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                        label: const Text('Agregar'),
                      ),
                    ],
                  ),
                  if (f.adjuntos.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Sin adjuntos. Puede agregar la firma del cliente o una foto.'),
                      ),
                    )
                  else
                    SizedBox(
                      height: 130,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final a in f.adjuntos) _MiniaturaAdjunto(a, onEliminar: () => _eliminarAdjunto(a)),
                        ],
                      ),
                    ),
                  if (f.tieneUbicacion) ...[
                    const _Seccion('Lugar de emisión'),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: SizedBox(
                        height: 180,
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: LatLng(f.latitud!, f.longitud!),
                            initialZoom: 15,
                            interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'edu.itla.facturacion_app',
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: LatLng(f.latitud!, f.longitud!),
                                  width: 40,
                                  height: 40,
                                  alignment: Alignment.topCenter,
                                  child: Icon(Icons.location_pin, size: 40, color: EstadoDgii.color(f.estado)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      '${f.latitud!.toStringAsFixed(5)}, ${f.longitud!.toStringAsFixed(5)}',
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado(this.f);
  final Factura f;

  @override
  Widget build(BuildContext context) {
    final color = EstadoDgii.color(f.estado);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('${f.tipoEcf} · ${f.nombreTipo}', style: Theme.of(context).textTheme.titleMedium)),
                Chip(
                  avatar: Icon(EstadoDgii.icono(f.estado), color: color, size: 18),
                  label: Text(f.anulada ? 'Anulada' : EstadoDgii.nombre(f.estado)),
                  side: BorderSide(color: color),
                ),
              ],
            ),
            SelectableText(f.ncf, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _Fila('Fecha', Formatos.fecha(f.fechaEmision ?? f.creado)),
            _Fila('Cliente', f.receptorTexto),
            if ((f.rncReceptor ?? '').isNotEmpty) _Fila('RNC', f.rncReceptor!),
            if ((f.trackId ?? '').isNotEmpty) _Fila('TrackId', f.trackId!),
            if ((f.mensajeDgii ?? '').isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('DGII: ${f.mensajeDgii}', style: TextStyle(color: color)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
    child: Text(texto, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
  );
}

class _Fila extends StatelessWidget {
  const _Fila(this.a, this.b, {this.fuerte = false});
  final String a, b;
  final bool fuerte;

  @override
  Widget build(BuildContext context) {
    final estilo = fuerte ? const TextStyle(fontSize: 18, fontWeight: FontWeight.bold) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(a, style: estilo),
          const SizedBox(width: 12),
          Expanded(
            child: Text(b, style: estilo, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _MiniaturaAdjunto extends StatelessWidget {
  const _MiniaturaAdjunto(this.a, {required this.onEliminar});
  final Adjunto a;
  final VoidCallback onEliminar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          GestureDetector(
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => Dialog(child: InteractiveViewer(child: Image.network(a.url))),
            ),
            child: Container(
              width: 120,
              height: 130,
              decoration: BoxDecoration(
                color: a.categoria == 'firma' ? Colors.white : null,
                border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.network(
                a.url,
                fit: a.categoria == 'firma' ? BoxFit.contain : BoxFit.cover,
                loadingBuilder: (c, child, p) => p == null ? child : const Center(child: CircularProgressIndicator()),
                errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
          Positioned(
            left: 6,
            bottom: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
              child: Text(a.categoria ?? 'foto', style: const TextStyle(color: Colors.white, fontSize: 11)),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: IconButton(
              style: IconButton.styleFrom(backgroundColor: Colors.black45),
              iconSize: 18,
              color: Colors.white,
              onPressed: onEliminar,
              icon: const Icon(Icons.delete_outline),
            ),
          ),
        ],
      ),
    );
  }
}
