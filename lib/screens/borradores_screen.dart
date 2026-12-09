import 'package:flutter/material.dart';

import '../services/borrador_service.dart';
import '../services/ubicacion_service.dart';
import '../utils/formatos.dart';
import '../widgets/comunes.dart';
import '../widgets/lista_paginada.dart';
import 'facturas/estado_emision_screen.dart';
import 'facturas/nueva_factura_screen.dart';
import 'facturas/pdf_screen.dart';

/// Borradores / proformas (extra): editar, ver proforma PDF, emitir o eliminar.
class BorradoresScreen extends StatefulWidget {
  const BorradoresScreen({super.key});

  @override
  State<BorradoresScreen> createState() => _BorradoresScreenState();
}

class _BorradoresScreenState extends State<BorradoresScreen> {
  final _svc = BorradorService();
  final _lista = GlobalKey<ListaPaginadaState<Borrador>>();
  bool _ocupado = false;

  Future<void> _editar(Borrador b) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NuevaFacturaScreen(
          borradorId: b.id,
          nombreBorrador: b.titulo,
          tipoInicial: b.tipoEcf,
          clienteInicial: b.cliente,
          lineasIniciales: b.lineas,
        ),
      ),
    );
    _lista.currentState?.recargar();
  }

  void _proforma(Borrador b) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) =>
          PdfScreen(titulo: 'Proforma · ${b.titulo}', nombreArchivo: 'proforma.pdf', cargar: () => _svc.pdf(b.id)),
    ),
  );

  Future<void> _emitir(Borrador b) async {
    if (!b.completo) {
      mostrarError(context, b.errorCalculo ?? 'El borrador está incompleto. Edítelo antes de emitir.');
      return;
    }
    final ok = await confirmar(
      context,
      titulo: 'Emitir borrador',
      mensaje: 'Se enviará "${b.titulo}" a la DGII por ${Formatos.dinero(b.total)} y el borrador se eliminará.',
      aceptar: 'Emitir',
    );
    if (!ok) return;
    setState(() {
      _ocupado = true;
    });
    try {
      final pos = await UbicacionService.instance.actual();
      final f = await _svc.emitir(b.id, latitud: pos.latitude, longitud: pos.longitude);
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => EstadoEmisionScreen(factura: f)));
      _lista.currentState?.recargar();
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

  Future<void> _eliminar(Borrador b) async {
    final ok = await confirmar(
      context,
      titulo: 'Eliminar borrador',
      mensaje: '¿Eliminar "${b.titulo}"?',
      aceptar: 'Eliminar',
      peligroso: true,
    );
    if (!ok) return;
    try {
      await _svc.eliminar(b.id);
      _lista.currentState?.recargar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Borradores y proformas'),
        bottom: _ocupado
            ? const PreferredSize(preferredSize: Size.fromHeight(3), child: LinearProgressIndicator())
            : null,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NuevaFacturaScreen(comoBorrador: true)),
          );
          _lista.currentState?.recargar();
        },
        icon: const Icon(Icons.note_add_outlined),
        label: const Text('Nuevo'),
      ),
      body: ListaPaginada<Borrador>(
        key: _lista,
        conBusqueda: false,
        iconoVacio: Icons.edit_note,
        textoVacio:
            'No hay borradores.\nGuarde una factura como borrador para enviarla luego o imprimirla como proforma.',
        cargar: (pagina, _) => _svc.listar(pagina: pagina),
        itemBuilder: (context, b, _) => Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: ListTile(
            leading: CircleAvatar(child: Text(b.tipoEcf ?? '?')),
            title: Text(b.titulo),
            subtitle: Text(
              '${b.items.length} líneas · ${Formatos.fechaHora(b.actualizado)}'
              '${b.completo ? '' : '\nIncompleto${b.errorCalculo != null ? ': ${b.errorCalculo}' : ''}'}',
            ),
            isThreeLine: !b.completo,
            onTap: () => _editar(b),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (b.total != null)
                  Text(Formatos.dinero(b.total), style: const TextStyle(fontWeight: FontWeight.bold)),
                PopupMenuButton<String>(
                  onSelected: (v) => switch (v) {
                    'pdf' => _proforma(b),
                    'emitir' => _emitir(b),
                    'eliminar' => _eliminar(b),
                    _ => _editar(b),
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'editar', child: Text('Editar')),
                    PopupMenuItem(value: 'pdf', child: Text('Ver proforma (PDF)')),
                    PopupMenuItem(value: 'emitir', child: Text('Emitir a la DGII')),
                    PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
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
