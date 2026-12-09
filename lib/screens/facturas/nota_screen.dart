import 'package:flutter/material.dart';

import '../../models/factura.dart';
import '../../services/factura_service.dart';
import '../../services/ubicacion_service.dart';
import '../../utils/formatos.dart';
import '../../utils/validadores.dart';
import '../../widgets/comunes.dart';

/// Emitir nota de crédito (34) o débito (33) sobre una factura aceptada.
/// Devuelve la nota emitida para mostrar su estado DGII.
class NotaScreen extends StatefulWidget {
  const NotaScreen({super.key, required this.factura, required this.credito});
  final Factura factura;
  final bool credito;

  @override
  State<NotaScreen> createState() => _NotaScreenState();
}

class _NotaScreenState extends State<NotaScreen> {
  final _form = GlobalKey<FormState>();
  final _motivo = TextEditingController();
  final _descripcion = TextEditingController();
  final _monto = TextEditingController();
  int _codigo = 1; // 1 anulación total, 3 corrección de montos
  int _tasa = 18;
  bool _emitiendo = false;

  bool get _conMonto => !widget.credito || _codigo == 3;

  @override
  void initState() {
    super.initState();
    if (!widget.credito) _codigo = 3;
    if (widget.factura.notas.isNotEmpty) _codigo = 3; // ya tiene notas: solo parcial
  }

  @override
  void dispose() {
    _motivo.dispose();
    _descripcion.dispose();
    _monto.dispose();
    super.dispose();
  }

  Future<void> _emitir() async {
    if (!_form.currentState!.validate()) return;
    final f = widget.factura;
    final monto = Formatos.aNumero(_monto.text) ?? 0;
    final maximo = f.saldo ?? f.total;
    if (widget.credito && _codigo == 3 && monto * (1 + _tasa / 100) > maximo + 0.01) {
      mostrarError(context, 'El crédito con ITBIS no puede superar el saldo (${Formatos.dinero(maximo)}).');
      return;
    }
    final ok = await confirmar(
      context,
      titulo: widget.credito ? 'Emitir nota de crédito' : 'Emitir nota de débito',
      mensaje: _codigo == 1 && widget.credito
          ? 'Se anulará completamente la factura ${f.ncf}.'
          : 'Se emitirá una nota por ${Formatos.dinero(monto)} + ITBIS sobre ${f.ncf}.',
      aceptar: 'Emitir',
      peligroso: widget.credito,
    );
    if (!ok || !mounted) return;

    setState(() {
      _emitiendo = true;
    });
    try {
      final pos = await UbicacionService.instance.actual();
      final lineas = _conMonto
          ? [LineaNueva(descripcion: _descripcion.text.trim(), precio: monto, tasaItbis: _tasa, bienServicio: 2)]
          : null;
      final svc = FacturaService();
      final nota = widget.credito
          ? await svc.notaCredito(
              f.id,
              codigo: _codigo,
              motivo: _motivo.text.trim(),
              latitud: pos.latitude,
              longitud: pos.longitude,
              lineas: lineas,
            )
          : await svc.notaDebito(
              f.id,
              motivo: _motivo.text.trim(),
              latitud: pos.latitude,
              longitud: pos.longitude,
              lineas: lineas!,
            );
      if (mounted) Navigator.pop(context, nota);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) {
        setState(() {
          _emitiendo = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.factura;
    const sep = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(title: Text(widget.credito ? 'Nota de crédito (34)' : 'Nota de débito (33)')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                title: Text('Factura ${f.ncf}'),
                subtitle: Text(
                  '${f.receptorTexto}\nTotal ${Formatos.dinero(f.total)} · Saldo ${Formatos.dinero(f.saldo ?? f.total)}',
                ),
                isThreeLine: true,
              ),
            ),
            sep,
            if (widget.credito) ...[
              RadioGroup<int>(
                groupValue: _codigo,
                onChanged: (v) {
                  setState(() {
                    _codigo = v ?? 1;
                  });
                },
                child: Column(
                  children: [
                    RadioListTile<int>(
                      value: 1,
                      enabled: f.notas.isEmpty,
                      title: const Text('Anulación total'),
                      subtitle: const Text('Copia todas las líneas; la factura queda anulada'),
                    ),
                    const RadioListTile<int>(
                      value: 3,
                      title: Text('Devolución / descuento parcial'),
                      subtitle: Text('Rebaja un monto del saldo'),
                    ),
                  ],
                ),
              ),
              sep,
            ],
            TextFormField(
              controller: _motivo,
              decoration: const InputDecoration(labelText: 'Motivo *', prefixIcon: Icon(Icons.edit_note)),
              validator: (v) => Validadores.requerido(v, 'El motivo'),
            ),
            if (_conMonto) ...[
              sep,
              TextFormField(
                controller: _descripcion,
                decoration: InputDecoration(
                  labelText: 'Descripción de la línea *',
                  hintText: widget.credito ? 'Devolución de 1 unidad' : 'Recargo por mora',
                ),
                validator: (v) => Validadores.requerido(v, 'La descripción'),
              ),
              sep,
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _monto,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Monto sin ITBIS *', prefixText: 'RD\$ '),
                      validator: (v) => Validadores.numeroPositivo(v, 'El monto'),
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
            ],
            const SizedBox(height: 24),
            BotonCarga(texto: 'Emitir nota', icono: Icons.send, cargando: _emitiendo, onPressed: _emitir),
          ],
        ),
      ),
    );
  }
}
