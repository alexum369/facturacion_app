import 'package:flutter/material.dart';

import '../../models/catalogo.dart';
import '../../models/cliente.dart';
import '../../services/catalogo_service.dart';
import '../../services/cliente_service.dart';
import '../../utils/validadores.dart';
import '../../widgets/comunes.dart';

/// Crear / editar cliente. Al escribir el RNC se puede consultar en la DGII
/// para llenar el nombre automáticamente.
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
class ClienteFormScreen extends StatefulWidget {
  const ClienteFormScreen({super.key, this.cliente});
  final Cliente? cliente;

  @override
  State<ClienteFormScreen> createState() => _ClienteFormScreenState();
}

class _ClienteFormScreenState extends State<ClienteFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _rnc = TextEditingController(text: widget.cliente?.rnc);
  late final _nombre = TextEditingController(text: widget.cliente?.nombre);
  late final _comercial = TextEditingController(text: widget.cliente?.nombreComercial);
  late final _telefono = TextEditingController(text: widget.cliente?.telefono);
  late final _correo = TextEditingController(text: widget.cliente?.correo);
  late final _direccion = TextEditingController(text: widget.cliente?.direccion);
  late final _notas = TextEditingController(text: widget.cliente?.notas);

  bool _guardando = false;
  bool _consultando = false;
  Contribuyente? _dgii;

  bool get _editando => widget.cliente?.id != null;

  @override
  void dispose() {
    for (final c in [_rnc, _nombre, _comercial, _telefono, _correo, _direccion, _notas]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _consultarRnc() async {
    final error = Validadores.rnc(_rnc.text);
    if (_rnc.text.trim().isEmpty || error != null) {
      mostrarError(context, error ?? 'Escriba el RNC o cédula');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _consultando = true;
    });
    try {
      final c = await CatalogoService.instance.consultarRnc(_rnc.text);
      if (!mounted) return;
      if (c == null) {
        mostrarError(context, 'El RNC no existe en la DGII');
      } else {
        setState(() {
          _dgii = c;
          _nombre.text = c.nombre;
          if ((c.nombreComercial ?? '').isNotEmpty) _comercial.text = c.nombreComercial!;
        });
      }
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) {
        setState(() {
          _consultando = false;
        });
      }
    }
  }

  String? _vacioANull(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _guardando = true;
    });
    final datos = Cliente(
      nombre: _nombre.text.trim(),
      rnc: _vacioANull(_rnc)?.replaceAll('-', ''),
      nombreComercial: _vacioANull(_comercial),
      telefono: _vacioANull(_telefono),
      correo: _vacioANull(_correo),
      direccion: _vacioANull(_direccion),
      notas: _vacioANull(_notas),
      latitud: widget.cliente?.latitud,
      longitud: widget.cliente?.longitud,
    );
    try {
      final svc = ClienteService();
      final r = _editando ? await svc.editar(widget.cliente!.id!, datos) : await svc.crear(datos);
      if (!mounted) return;
      mostrarMensaje(context, _editando ? 'Cliente actualizado' : 'Cliente creado');
      Navigator.pop(context, r);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const sep = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(title: Text(_editando ? 'Editar cliente' : 'Nuevo cliente')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _rnc,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'RNC o cédula',
                      helperText: 'Opcional (9 u 11 dígitos)',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    validator: (v) => Validadores.rnc(v),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 56,
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                    onPressed: _consultando ? null : _consultarRnc,
                    icon: _consultando
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.travel_explore),
                    label: const Text('DGII'),
                  ),
                ),
              ],
            ),
            if (_dgii != null) _TarjetaDgii(_dgii!),
            sep,
            TextFormField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nombre / razón social *',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => Validadores.requerido(v, 'El nombre'),
            ),
            sep,
            TextFormField(
              controller: _comercial,
              decoration: const InputDecoration(labelText: 'Nombre comercial', prefixIcon: Icon(Icons.store_outlined)),
            ),
            sep,
            TextFormField(
              controller: _telefono,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Teléfono', prefixIcon: Icon(Icons.phone_outlined)),
              validator: Validadores.telefono,
            ),
            sep,
            TextFormField(
              controller: _correo,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Correo', prefixIcon: Icon(Icons.email_outlined)),
              validator: Validadores.correoOpcional,
            ),
            sep,
            TextFormField(
              controller: _direccion,
              decoration: const InputDecoration(labelText: 'Dirección', prefixIcon: Icon(Icons.location_on_outlined)),
            ),
            sep,
            TextFormField(
              controller: _notas,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notas', prefixIcon: Icon(Icons.notes)),
            ),
            const SizedBox(height: 24),
            BotonCarga(texto: 'Guardar', icono: Icons.save_outlined, cargando: _guardando, onPressed: _guardar),
          ],
        ),
      ),
    );
  }
}

class _TarjetaDgii extends StatelessWidget {
  const _TarjetaDgii(this.c);
  final Contribuyente c;

  @override
  Widget build(BuildContext context) {
    final activo = (c.estado ?? '').toUpperCase().contains('ACTIVO');
    return Card(
      margin: const EdgeInsets.only(top: 12),
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.verified_outlined, size: 18),
                const SizedBox(width: 6),
                const Text('Datos de la DGII', style: TextStyle(fontWeight: FontWeight.bold)),
                const Spacer(),
                Chip(
                  label: Text(c.estado ?? '—'),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: activo ? Colors.green.shade100 : Colors.orange.shade100,
                ),
              ],
            ),
            Text(c.nombre),
            if ((c.actividad ?? '').isNotEmpty) Text(c.actividad!, style: Theme.of(context).textTheme.bodySmall),
            if ((c.facturadorElectronico ?? '').isNotEmpty)
              Text('Facturador electrónico: ${c.facturadorElectronico}', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
