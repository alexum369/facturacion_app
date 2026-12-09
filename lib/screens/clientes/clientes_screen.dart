import 'package:flutter/material.dart';

import '../../models/cliente.dart';
import '../../services/cliente_service.dart';
import '../../widgets/comunes.dart';
import '../../widgets/lista_paginada.dart';
import 'cliente_form_screen.dart';

/// Listado de clientes con búsqueda, crear, editar y eliminar (Módulo II).
/// Si [seleccionar] es true, al tocar un cliente se devuelve (para la factura).
class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key, this.seleccionar = false});
  final bool seleccionar;

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  final _servicio = ClienteService();
  final _lista = GlobalKey<ListaPaginadaState<Cliente>>();

  Future<void> _abrirFormulario([Cliente? c]) async {
    final guardado = await Navigator.push<Cliente>(
      context,
      MaterialPageRoute(builder: (_) => ClienteFormScreen(cliente: c)),
    );
    if (guardado == null || !mounted) return;
    if (widget.seleccionar && c == null) {
      Navigator.pop(context, guardado);
      return;
    }
    _lista.currentState?.recargar();
  }

  Future<void> _eliminar(Cliente c) async {
    final ok = await confirmar(
      context,
      titulo: 'Eliminar cliente',
      mensaje: '¿Eliminar a "${c.nombre}"? Esta acción no se puede deshacer.',
      aceptar: 'Eliminar',
      peligroso: true,
    );
    if (!ok || !mounted) return;
    try {
      await _servicio.eliminar(c.id!);
      if (!mounted) return;
      mostrarMensaje(context, 'Cliente eliminado');
      _lista.currentState?.recargar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.seleccionar ? 'Seleccionar cliente' : 'Clientes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirFormulario,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Nuevo'),
      ),
      body: ListaPaginada<Cliente>(
        key: _lista,
        textoBusqueda: 'Buscar por nombre o RNC…',
        iconoVacio: Icons.people_outline,
        textoVacio: 'No hay clientes. Toque "Nuevo" para agregar uno.',
        cargar: (pagina, q) => _servicio.listar(buscar: q, pagina: pagina),
        itemBuilder: (context, c, _) => Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: ListTile(
            leading: CircleAvatar(child: Text(c.nombre.isEmpty ? '?' : c.nombre[0].toUpperCase())),
            title: Text(c.nombre),
            subtitle: Text(
              [
                if (c.tieneRnc) 'RNC ${c.rnc}' else 'Consumidor final',
                if ((c.telefono ?? '').isNotEmpty) c.telefono!,
              ].join('  ·  '),
            ),
            onTap: widget.seleccionar ? () => Navigator.pop(context, c) : () => _abrirFormulario(c),
            trailing: widget.seleccionar
                ? const Icon(Icons.chevron_right)
                : PopupMenuButton<String>(
                    onSelected: (v) => v == 'editar' ? _abrirFormulario(c) : _eliminar(c),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'editar', child: Text('Editar')),
                      PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
