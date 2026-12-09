import 'package:flutter/material.dart';

import '../../models/catalogo.dart';
import '../../models/producto.dart';
import '../../services/catalogo_service.dart';
import '../../services/producto_service.dart';
import '../../utils/formatos.dart';
import '../../utils/validadores.dart';
import '../../widgets/comunes.dart';

/// Crear / editar producto o servicio (precio, ITBIS, unidad DGII).
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
class ProductoFormScreen extends StatefulWidget {
  const ProductoFormScreen({super.key, this.producto});
  final Producto? producto;

  @override
  State<ProductoFormScreen> createState() => _ProductoFormScreenState();
}

class _ProductoFormScreenState extends State<ProductoFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.producto?.nombre);
  late final _codigo = TextEditingController(text: widget.producto?.codigo);
  late final _precio = TextEditingController(
    text: widget.producto == null ? '' : widget.producto!.precio.toStringAsFixed(2),
  );
  late final _categoria = TextEditingController(text: widget.producto?.categoria);
  late final _descripcion = TextEditingController(text: widget.producto?.descripcion);

  late int _tasa = widget.producto?.tasaItbis ?? 18;
  late int _bienServicio = widget.producto?.bienServicio ?? 1;
  late int _unidad = widget.producto?.unidadMedida ?? 47;
  late bool _activo = widget.producto?.activo ?? true;

  late final Future<List<OpcionCatalogo>> _unidades = CatalogoService.instance.catalogo('unidades_medida');
  bool _guardando = false;

  bool get _editando => widget.producto?.id != null;

  @override
  void initState() {
    super.initState();
    _precio.addListener(() {
      setState(() {}); // refresca el precio con ITBIS
    });
  }

  @override
  void dispose() {
    for (final c in [_nombre, _codigo, _precio, _categoria, _descripcion]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _texto(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _guardando = true;
    });
    final datos = Producto(
      nombre: _nombre.text.trim(),
      precio: Formatos.aNumero(_precio.text) ?? 0,
      codigo: _texto(_codigo),
      categoria: _texto(_categoria),
      descripcion: _texto(_descripcion),
      tasaItbis: _tasa,
      unidadMedida: _unidad,
      bienServicio: _bienServicio,
      activo: _activo,
    );
    try {
      final svc = ProductoService();
      final r = _editando ? await svc.editar(widget.producto!.id!, datos) : await svc.crear(datos);
      if (!mounted) return;
      mostrarMensaje(context, _editando ? 'Actualizado' : 'Creado');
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
    final precio = Formatos.aNumero(_precio.text) ?? 0;
    return Scaffold(
      appBar: AppBar(title: Text(_editando ? 'Editar' : 'Nuevo producto / servicio')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 1, label: Text('Producto'), icon: Icon(Icons.inventory_2_outlined)),
                ButtonSegment(value: 2, label: Text('Servicio'), icon: Icon(Icons.handyman_outlined)),
              ],
              selected: {_bienServicio},
              onSelectionChanged: (s) {
                setState(() {
                  _bienServicio = s.first;
                });
              },
            ),
            sep,
            TextFormField(
              controller: _nombre,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nombre *', prefixIcon: Icon(Icons.label_outline)),
              validator: (v) => Validadores.requerido(v, 'El nombre'),
            ),
            sep,
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _precio,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Precio sin ITBIS *', prefixText: 'RD\$ '),
                    validator: (v) => Validadores.numeroPositivo(v, 'El precio'),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 128,
                  child: DropdownButtonFormField<int>(
                    initialValue: _tasa,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'ITBIS'),
                    items: const [
                      DropdownMenuItem(value: 18, child: Text('18%')),
                      DropdownMenuItem(value: 16, child: Text('16%')),
                      DropdownMenuItem(value: 0, child: Text('Exento')),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _tasa = v ?? 18;
                      });
                    },
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                'Precio con ITBIS: ${Formatos.dinero(precio * (1 + _tasa / 100))}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            sep,
            FutureBuilder<List<OpcionCatalogo>>(
              future: _unidades,
              builder: (context, snap) {
                final items = snap.data ?? [OpcionCatalogo('$_unidad', 'Unidad')];
                final existe = items.any((o) => o.codigoInt == _unidad);
                return DropdownButtonFormField<int>(
                  initialValue: existe ? _unidad : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Unidad de medida',
                    prefixIcon: const Icon(Icons.straighten),
                    suffixIcon: snap.connectionState == ConnectionState.waiting
                        ? const Padding(padding: EdgeInsets.all(14), child: CircularProgressIndicator(strokeWidth: 2))
                        : null,
                  ),
                  items: [
                    for (final o in items)
                      if (o.codigoInt != null) DropdownMenuItem(value: o.codigoInt, child: Text(o.nombre)),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _unidad = v ?? 47;
                    });
                  },
                );
              },
            ),
            sep,
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _codigo,
                    decoration: const InputDecoration(labelText: 'Código / SKU'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _categoria,
                    decoration: const InputDecoration(labelText: 'Categoría'),
                  ),
                ),
              ],
            ),
            sep,
            TextFormField(
              controller: _descripcion,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Descripción'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Activo'),
              subtitle: const Text('Los inactivos no se ofrecen al facturar'),
              value: _activo,
              onChanged: (v) {
                setState(() {
                  _activo = v;
                });
              },
            ),
            const SizedBox(height: 16),
            BotonCarga(texto: 'Guardar', icono: Icons.save_outlined, cargando: _guardando, onPressed: _guardar),
          ],
        ),
      ),
    );
  }
}
