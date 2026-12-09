import 'package:flutter/material.dart';

import '../../models/producto.dart';
import '../../services/producto_service.dart';
import '../../utils/formatos.dart';
import '../../widgets/comunes.dart';
import '../../widgets/lista_paginada.dart';
import 'producto_form_screen.dart';

/// Listado de productos y servicios con filtro por tipo (Módulo II + extra).
/// Si [seleccionar] es true, al tocar uno se devuelve (para la factura).
class ProductosScreen extends StatefulWidget {
  const ProductosScreen({super.key, this.seleccionar = false});
  final bool seleccionar;

  @override
  State<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends State<ProductosScreen> {
  final _servicio = ProductoService();
  final _lista = GlobalKey<ListaPaginadaState<Producto>>();
  String? _tipo; // null = todos

  Future<void> _abrirFormulario([Producto? p]) async {
    final guardado = await Navigator.push<Producto>(
      context,
      MaterialPageRoute(builder: (_) => ProductoFormScreen(producto: p)),
    );
    if (guardado == null || !mounted) return;
    if (widget.seleccionar && p == null) {
      Navigator.pop(context, guardado);
      return;
    }
    _lista.currentState?.recargar();
  }

  Future<void> _eliminar(Producto p) async {
    final ok = await confirmar(
      context,
      titulo: 'Eliminar',
      mensaje: '¿Eliminar "${p.nombre}"?',
      aceptar: 'Eliminar',
      peligroso: true,
    );
    if (!ok || !mounted) return;
    try {
      await _servicio.eliminar(p.id!);
      if (!mounted) return;
      mostrarMensaje(context, 'Eliminado');
      _lista.currentState?.recargar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  void _filtrar(String? tipo) {
    setState(() {
      _tipo = tipo;
    });
    _lista.currentState?.recargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.seleccionar ? 'Agregar producto' : 'Productos y servicios')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirFormulario,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: ListaPaginada<Producto>(
        key: _lista,
        textoBusqueda: 'Buscar por nombre o código…',
        iconoVacio: Icons.inventory_2_outlined,
        textoVacio: 'No hay productos. Toque "Nuevo" para agregar uno.',
        encabezado: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: SegmentedButton<String?>(
            segments: const [
              ButtonSegment(value: null, label: Text('Todos')),
              ButtonSegment(value: 'producto', label: Text('Productos'), icon: Icon(Icons.inventory_2_outlined)),
              ButtonSegment(value: 'servicio', label: Text('Servicios'), icon: Icon(Icons.handyman_outlined)),
            ],
            selected: {_tipo},
            showSelectedIcon: false,
            onSelectionChanged: (s) => _filtrar(s.first),
          ),
        ),
        cargar: (pagina, q) => _servicio.listar(buscar: q, tipo: _tipo, pagina: pagina),
        itemBuilder: (context, p, _) => Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: ListTile(
            leading: CircleAvatar(child: Icon(p.esServicio ? Icons.handyman_outlined : Icons.inventory_2_outlined)),
            title: Text(p.nombre),
            subtitle: Text(
              [
                if ((p.codigo ?? '').isNotEmpty) p.codigo!,
                p.esServicio ? 'Servicio' : 'Producto',
                'ITBIS ${p.tasaItbis}%',
                if (!p.activo) 'INACTIVO',
              ].join('  ·  '),
            ),
            onTap: widget.seleccionar ? () => Navigator.pop(context, p) : () => _abrirFormulario(p),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(Formatos.dinero(p.precio), style: const TextStyle(fontWeight: FontWeight.bold)),
                if (!widget.seleccionar)
                  PopupMenuButton<String>(
                    onSelected: (v) => v == 'editar' ? _abrirFormulario(p) : _eliminar(p),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'editar', child: Text('Editar')),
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
