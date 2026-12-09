import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../models/catalogo.dart';
import '../../models/cliente.dart';
import '../../models/factura.dart';
import '../../models/producto.dart';
import '../../services/borrador_service.dart';
import '../../services/catalogo_service.dart';
import '../../services/factura_service.dart';
import '../../services/ubicacion_service.dart';
import '../../utils/formatos.dart';
import '../../utils/validadores.dart';
import '../../widgets/comunes.dart';
import '../clientes/clientes_screen.dart';
import '../productos/productos_screen.dart';
import 'estado_emision_screen.dart';

/// Emitir factura electrónica 31/32/44/45 (Módulo III).
/// 1) tipo y cliente  2) productos y cantidades  3) totales calculados por el API
/// 4) ubicación GPS real  5) emitir y ver la respuesta de la DGII.
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
class NuevaFacturaScreen extends StatefulWidget {
  const NuevaFacturaScreen({
    super.key,
    this.lineasIniciales,
    this.clienteInicial,
    this.tipoInicial,
    this.borradorId,
    this.nombreBorrador,
    this.comoBorrador = false,
  });

  /// Para convertir un borrador en factura.
  final List<LineaNueva>? lineasIniciales;
  final Cliente? clienteInicial;
  final String? tipoInicial;

  /// Si viene de un borrador, "Guardar" lo actualiza y al emitir se elimina.
  final String? borradorId;
  final String? nombreBorrador;

  /// Abierta desde Borradores para crear uno nuevo.
  final bool comoBorrador;

  @override
  State<NuevaFacturaScreen> createState() => _NuevaFacturaScreenState();
}

class _NuevaFacturaScreenState extends State<NuevaFacturaScreen> {
  final _servicio = FacturaService();
  final _notas = TextEditingController();

  // uid único por pantalla: si se reintenta tras un error de red no se duplica.
  final _uid = 'app-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(99999)}';

  late String _tipo = widget.tipoInicial ?? '32';
  late Cliente? _cliente = widget.clienteInicial;
  late final List<LineaNueva> _lineas = [...?widget.lineasIniciales];
  int _formaPago = 1;
  int _tipoPago = 1;

  Calculo? _calculo;
  bool _calculando = false;
  Object? _errorCalculo;
  Timer? _espera;

  Position? _posicion = UbicacionService.instance.ultima;
  bool _buscandoGps = false;
  String? _errorGps;

  bool _emitiendo = false;
  bool _guardandoBorrador = false;
  late String? _borradorId = widget.borradorId;
  bool get _modoBorrador => widget.comoBorrador || _borradorId != null;

  late final Future<List<OpcionCatalogo>> _formasPago = CatalogoService.instance.catalogo('formas_pago');

  @override
  void initState() {
    super.initState();
    _obtenerUbicacion();
    if (_lineas.isNotEmpty) _recalcular();
  }

  @override
  void dispose() {
    _espera?.cancel();
    _notas.dispose();
    super.dispose();
  }

  // ---------------- Ubicación ----------------

  Future<void> _obtenerUbicacion() async {
    setState(() {
      _buscandoGps = true;
      _errorGps = null;
    });
    try {
      final p = await UbicacionService.instance.actual();
      if (mounted) {
        setState(() {
          _posicion = p;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorGps = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _buscandoGps = false;
        });
      }
    }
  }

  // ---------------- Validación por tipo ----------------

  /// Mensaje que impide emitir según el tipo de e-CF, o null si todo está bien.
  String? get _problema {
    if (_lineas.isEmpty) return 'Agregue al menos un producto o servicio.';
    final rnc = _cliente?.rnc ?? '';
    if (_tipo != '32') {
      if (_cliente == null || !_cliente!.tieneRnc) {
        return 'El tipo $_tipo (${tiposEcf[_tipo]}) requiere un cliente con RNC.';
      }
      if (Validadores.rnc(rnc) != null) return 'El RNC del cliente no es válido.';
      if (_tipo == '45' && !rnc.startsWith('4')) {
        return 'Gubernamental (45): el RNC de la entidad debe empezar con 4.';
      }
    }
    if (_posicion == null) return 'Falta la ubicación GPS del teléfono.';
    return null;
  }

  // ---------------- Totales (API /facturas/calcular) ----------------

  void _recalcular() {
    _espera?.cancel();
    if (_lineas.isEmpty) {
      setState(() {
        _calculo = null;
        _errorCalculo = null;
      });
      return;
    }
    // Espera 500 ms para no gastar llamadas mientras el usuario toca +/-.
    _espera = Timer(const Duration(milliseconds: 500), () async {
      setState(() {
        _calculando = true;
      });
      try {
        final c = await _servicio.calcular(tipoEcf: _tipo, lineas: _lineas, clienteId: _cliente?.id);
        if (mounted) {
          setState(() {
            _calculo = c;
            _errorCalculo = null;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _errorCalculo = e;
          });
        }
      } finally {
        if (mounted) {
          setState(() {
            _calculando = false;
          });
        }
      }
    });
  }

  // ---------------- Acciones ----------------

  Future<void> _elegirCliente() async {
    final c = await Navigator.push<Cliente>(
      context,
      MaterialPageRoute(builder: (_) => const ClientesScreen(seleccionar: true)),
    );
    if (c == null) return;
    setState(() {
      _cliente = c;
    });
    _recalcular();
  }

  Future<void> _agregarDelCatalogo() async {
    final p = await Navigator.push<Producto>(
      context,
      MaterialPageRoute(builder: (_) => const ProductosScreen(seleccionar: true)),
    );
    if (p == null || !mounted) return;
    if (!p.activo) {
      mostrarError(context, '"${p.nombre}" está inactivo.');
      return;
    }
    // Si ya está en la factura, suma 1 en vez de repetir la línea.
    final existente = _lineas.where((l) => l.producto?.id == p.id).firstOrNull;
    setState(() {
      if (existente != null) {
        existente.cantidad += 1;
      } else {
        _lineas.add(LineaNueva.deProducto(p));
      }
    });
    _recalcular();
  }

  Future<void> _editarLinea([LineaNueva? linea]) async {
    final r = await showModalBottomSheet<LineaNueva>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FormLinea(linea: linea),
    );
    if (r == null) return;
    setState(() {
      if (linea == null) _lineas.add(r);
    });
    _recalcular();
  }

  void _cambiarCantidad(LineaNueva l, double delta) {
    final nueva = l.cantidad + delta;
    if (nueva <= 0) return;
    setState(() {
      l.cantidad = nueva;
    });
    _recalcular();
  }

  void _quitar(LineaNueva l) {
    setState(() {
      _lineas.remove(l);
    });
    _recalcular();
  }

  Future<void> _emitir() async {
    final problema = _problema;
    if (problema != null) {
      mostrarError(context, problema);
      return;
    }
    if (_calculo != null && !_calculo!.validaParaEmitir) {
      mostrarError(context, _calculo!.avisos.isNotEmpty ? _calculo!.avisos.join('\n') : 'La factura no es válida.');
      return;
    }
    final total = _calculo?.total ?? _lineas.fold<double>(0, (s, l) => s + l.importe + l.itbis);
    final ok = await confirmar(
      context,
      titulo: 'Emitir factura ${tiposEcf[_tipo]}',
      mensaje:
          'Se enviará a la DGII una factura tipo $_tipo por ${Formatos.dinero(total)} a nombre de '
          '${_cliente?.nombre ?? 'Consumidor final'}.\n\nUna vez emitida no se puede editar (solo con notas de crédito).',
      aceptar: 'Emitir',
    );
    if (!ok || !mounted) return;

    setState(() {
      _emitiendo = true;
    });
    try {
      // Ubicación fresca justo al emitir (la factura debe llevar dónde se emitió).
      final pos = await UbicacionService.instance.actual().catchError((_) => _posicion!);
      final f = await _servicio.emitir(
        tipoEcf: _tipo,
        lineas: _lineas,
        latitud: pos.latitude,
        longitud: pos.longitude,
        uid: _uid,
        clienteId: _cliente?.id,
        rncReceptor: _cliente?.rnc,
        razonSocial: _cliente?.nombre,
        direccion: _cliente?.direccion,
        formaPago: _formaPago,
        tipoPago: _tipoPago,
        notas: _notas.text.trim(),
      );
      // Si venía de un borrador ya no hace falta conservarlo.
      if (_borradorId != null) BorradorService().eliminar(_borradorId!).ignore();
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => EstadoEmisionScreen(factura: f)));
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

  /// Guarda (o actualiza) la factura como borrador / proforma en el servidor.
  Future<void> _guardarBorrador() async {
    if (_lineas.isEmpty) {
      mostrarError(context, 'Agregue al menos una línea.');
      return;
    }
    if (_tipo != '31' && _tipo != '32') {
      mostrarError(context, 'Solo las facturas 31 y 32 se pueden guardar como borrador.');
      return;
    }
    final ctrl = TextEditingController(text: widget.nombreBorrador ?? _cliente?.nombre ?? 'Pedido');
    final nombre = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Guardar borrador'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nombre'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Guardar')),
        ],
      ),
    );
    ctrl.dispose();
    if (nombre == null || nombre.isEmpty || !mounted) return;
    setState(() {
      _guardandoBorrador = true;
    });
    try {
      final b = await BorradorService().guardar(
        id: _borradorId,
        nombre: nombre,
        tipoEcf: _tipo,
        lineas: _lineas,
        cliente: _cliente,
        formaPago: _formaPago,
        tipoPago: _tipoPago,
        notas: _notas.text.trim(),
      );
      if (b.id.isNotEmpty) _borradorId = b.id;
      if (!mounted) return;
      mostrarMensaje(context, 'Borrador guardado');
      if (_modoBorrador) Navigator.pop(context);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) {
        setState(() {
          _guardandoBorrador = false;
        });
      }
    }
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_modoBorrador ? 'Borrador' : 'Nueva factura'),
        actions: [
          IconButton(
            tooltip: 'Guardar como borrador / proforma',
            onPressed: _guardandoBorrador || _emitiendo ? null : _guardarBorrador,
            icon: _guardandoBorrador
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _Titulo('Tipo de comprobante'),
          DropdownButtonFormField<String>(
            initialValue: _tipo,
            isExpanded: true,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.receipt_long)),
            items: [
              for (final e in tiposEcf.entries) DropdownMenuItem(value: e.key, child: Text('${e.key} · ${e.value}')),
            ],
            onChanged: (v) {
              setState(() {
                _tipo = v ?? '32';
              });
              _recalcular();
            },
          ),
          if (_tipo == '44') const _Nota('Regímenes especiales: todas las líneas se emiten exentas de ITBIS.'),
          if (_tipo == '45') const _Nota('Gubernamental: el RNC del cliente debe empezar con 4.'),

          _Titulo('Cliente'),
          Card(
            child: ListTile(
              leading: CircleAvatar(child: Icon(_cliente == null ? Icons.person_outline : Icons.business)),
              title: Text(_cliente?.nombre ?? (_tipo == '32' ? 'Consumidor final' : 'Seleccione un cliente')),
              subtitle: Text(
                _cliente == null
                    ? (_tipo == '32' ? 'Opcional en facturas de consumo' : 'Obligatorio: debe tener RNC')
                    : (_cliente!.tieneRnc ? 'RNC ${_cliente!.rnc}' : 'Sin RNC'),
              ),
              trailing: _cliente == null
                  ? const Icon(Icons.chevron_right)
                  : IconButton(
                      tooltip: 'Quitar cliente',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        setState(() {
                          _cliente = null;
                        });
                        _recalcular();
                      },
                    ),
              onTap: _elegirCliente,
            ),
          ),

          Row(
            children: [
              const Expanded(child: _Titulo('Productos y servicios')),
              TextButton.icon(
                onPressed: () => _editarLinea(),
                icon: const Icon(Icons.edit_note, size: 18),
                label: const Text('Libre'),
              ),
            ],
          ),
          if (_lineas.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('Aún no hay líneas.', textAlign: TextAlign.center),
              ),
            ),
          for (final l in _lineas)
            _TarjetaLinea(
              linea: l,
              exento: _tipo == '44',
              onMas: () => _cambiarCantidad(l, 1),
              onMenos: () => _cambiarCantidad(l, -1),
              onEditar: () => _editarLinea(l),
              onQuitar: () => _quitar(l),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _agregarDelCatalogo,
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('Agregar del catálogo'),
          ),

          _Titulo('Pago'),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _tipoPago,
                  decoration: const InputDecoration(labelText: 'Condición'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Contado')),
                    DropdownMenuItem(value: 2, child: Text('Crédito')),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _tipoPago = v ?? 1;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FutureBuilder<List<OpcionCatalogo>>(
                  future: _formasPago,
                  builder: (context, snap) {
                    final ops = snap.data ?? const [OpcionCatalogo('1', 'Efectivo')];
                    return DropdownButtonFormField<int>(
                      initialValue: _formaPago,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Forma de pago'),
                      items: [
                        for (final o in ops)
                          if (o.codigoInt != null)
                            DropdownMenuItem(
                              value: o.codigoInt,
                              child: Text(o.nombre, overflow: TextOverflow.ellipsis),
                            ),
                      ],
                      onChanged: (v) {
                        setState(() {
                          _formaPago = v ?? 1;
                        });
                      },
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notas,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Notas (se imprimen en el PDF)',
              prefixIcon: Icon(Icons.notes),
            ),
          ),

          _Titulo('Ubicación de emisión'),
          Card(
            child: ListTile(
              leading: _buscandoGps
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : Icon(
                      _posicion != null ? Icons.my_location : Icons.location_disabled,
                      color: _posicion != null ? Colors.green : tema.colorScheme.error,
                    ),
              title: Text(
                _posicion != null
                    ? '${_posicion!.latitude.toStringAsFixed(5)}, ${_posicion!.longitude.toStringAsFixed(5)}'
                    : (_buscandoGps ? 'Obteniendo ubicación GPS…' : 'Sin ubicación'),
              ),
              subtitle: Text(
                _errorGps ??
                    (_posicion != null
                        ? 'Precisión ±${_posicion!.accuracy.toStringAsFixed(0)} m'
                        : 'Requerida para emitir'),
              ),
              trailing: IconButton(
                tooltip: 'Actualizar',
                icon: const Icon(Icons.refresh),
                onPressed: _buscandoGps ? null : _obtenerUbicacion,
              ),
            ),
          ),

          _Titulo('Totales'),
          _Totales(calculo: _calculo, cargando: _calculando, error: _errorCalculo, onReintentar: _recalcular),
          const SizedBox(height: 20),
          if (_problema != null && _lineas.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _problema!,
                style: TextStyle(color: tema.colorScheme.error),
                textAlign: TextAlign.center,
              ),
            ),
          if (_modoBorrador) ...[
            OutlinedButton.icon(
              onPressed: _guardandoBorrador ? null : _guardarBorrador,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar borrador'),
            ),
            const SizedBox(height: 12),
          ],
          BotonCarga(
            texto: _emitiendo ? 'Enviando a la DGII…' : 'Emitir factura',
            icono: Icons.send,
            cargando: _emitiendo,
            onPressed: _lineas.isEmpty || _calculando ? null : _emitir,
          ),
        ],
      ),
    );
  }
}

// ======================= Widgets internos =======================

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(texto, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
  );
}

class _Nota extends StatelessWidget {
  const _Nota(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      children: [
        const Icon(Icons.info_outline, size: 16),
        const SizedBox(width: 6),
        Expanded(child: Text(texto, style: Theme.of(context).textTheme.bodySmall)),
      ],
    ),
  );
}

class _TarjetaLinea extends StatelessWidget {
  const _TarjetaLinea({
    required this.linea,
    required this.exento,
    required this.onMas,
    required this.onMenos,
    required this.onEditar,
    required this.onQuitar,
  });

  final LineaNueva linea;
  final bool exento;
  final VoidCallback onMas, onMenos, onEditar, onQuitar;

  @override
  Widget build(BuildContext context) {
    final l = linea;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onEditar,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.descripcion, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(
                      '${Formatos.dinero(l.precio)} · ITBIS ${exento ? 0 : l.tasaItbis}%'
                      '${l.descuento > 0 ? ' · Desc. ${Formatos.dinero(l.descuento)}' : ''}'
                      '${l.bienServicio == 2 ? ' · Servicio' : ''}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(Formatos.dinero(l.importe), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            IconButton(onPressed: l.cantidad > 1 ? onMenos : null, icon: const Icon(Icons.remove_circle_outline)),
            Text(Formatos.numero(l.cantidad), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            IconButton(onPressed: onMas, icon: const Icon(Icons.add_circle_outline)),
            IconButton(onPressed: onQuitar, icon: const Icon(Icons.delete_outline), tooltip: 'Quitar'),
          ],
        ),
      ),
    );
  }
}

class _Totales extends StatelessWidget {
  const _Totales({required this.calculo, required this.cargando, this.error, required this.onReintentar});
  final Calculo? calculo;
  final bool cargando;
  final Object? error;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    final c = calculo;
    Widget fila(String a, double v, {bool fuerte = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(a, style: fuerte ? const TextStyle(fontSize: 18, fontWeight: FontWeight.bold) : null),
          ),
          Text(Formatos.dinero(v), style: fuerte ? const TextStyle(fontSize: 18, fontWeight: FontWeight.bold) : null),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (cargando) const LinearProgressIndicator(),
            if (error != null)
              Row(
                children: [
                  Expanded(child: Text('No se pudo calcular: ${error is Exception ? error.toString() : error}')),
                  TextButton(onPressed: onReintentar, child: const Text('Reintentar')),
                ],
              )
            else if (c == null)
              const Text('Agregue líneas para ver los totales.')
            else ...[
              if (c.descuentos > 0) fila('Descuentos', -c.descuentos),
              fila('Subtotal', c.subtotal),
              if (c.itbis18 > 0) fila('ITBIS 18%', c.itbis18),
              if (c.itbis16 > 0) fila('ITBIS 16%', c.itbis16),
              if (c.exento > 0) fila('Exento', c.exento),
              fila('Total ITBIS', c.totalItbis),
              const Divider(),
              fila('TOTAL', c.total, fuerte: true),
              if (c.envioDgii != null) Text('Envío DGII: ${c.envioDgii}', style: Theme.of(context).textTheme.bodySmall),
              for (final a in c.avisos)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber,
                        size: 16,
                        color: c.validaParaEmitir ? Colors.orange : Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: 6),
                      Expanded(child: Text(a, style: Theme.of(context).textTheme.bodySmall)),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Hoja inferior para crear/editar una línea libre (sin catálogo).
class _FormLinea extends StatefulWidget {
  const _FormLinea({this.linea});
  final LineaNueva? linea;

  @override
  State<_FormLinea> createState() => _FormLineaState();
}

class _FormLineaState extends State<_FormLinea> {
  final _form = GlobalKey<FormState>();
  late final _desc = TextEditingController(text: widget.linea?.descripcion);
  late final _precio = TextEditingController(text: widget.linea?.precio.toStringAsFixed(2));
  late final _cant = TextEditingController(text: Formatos.numero(widget.linea?.cantidad ?? 1));
  late final _descuento = TextEditingController(
    text: (widget.linea?.descuento ?? 0) > 0 ? widget.linea!.descuento.toStringAsFixed(2) : '',
  );
  late int _tasa = widget.linea?.tasaItbis ?? 18;
  late int _bs = widget.linea?.bienServicio ?? 1;

  @override
  void dispose() {
    for (final c in [_desc, _precio, _cant, _descuento]) {
      c.dispose();
    }
    super.dispose();
  }

  void _guardar() {
    if (!_form.currentState!.validate()) return;
    final precio = Formatos.aNumero(_precio.text) ?? 0;
    final cant = Formatos.aNumero(_cant.text) ?? 1;
    final desc = Formatos.aNumero(_descuento.text) ?? 0;
    if (desc > precio * cant) {
      mostrarError(context, 'El descuento no puede ser mayor que el importe.');
      return;
    }
    final l = widget.linea ?? LineaNueva(descripcion: '', precio: 0);
    l
      ..descripcion = _desc.text.trim()
      ..precio = precio
      ..cantidad = cant
      ..descuento = desc
      ..tasaItbis = _tasa
      ..bienServicio = _bs;
    Navigator.pop(context, l);
  }

  @override
  Widget build(BuildContext context) {
    const sep = SizedBox(height: 12);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.linea == null ? 'Línea libre' : 'Editar línea',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              sep,
              TextFormField(
                controller: _desc,
                enabled: widget.linea?.producto == null,
                decoration: const InputDecoration(labelText: 'Descripción *'),
                validator: (v) => Validadores.requerido(v, 'La descripción'),
              ),
              sep,
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _precio,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Precio *', prefixText: 'RD\$ '),
                      validator: (v) => Validadores.numeroPositivo(v, 'El precio'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 100,
                    child: TextFormField(
                      controller: _cant,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Cant. *'),
                      validator: (v) => Validadores.numeroPositivo(v, 'La cantidad'),
                    ),
                  ),
                ],
              ),
              sep,
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _descuento,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Descuento', prefixText: 'RD\$ '),
                      validator: (v) => Validadores.numeroNoNegativo(v, 'El descuento'),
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
              sep,
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 1, label: Text('Bien')),
                  ButtonSegment(value: 2, label: Text('Servicio')),
                ],
                selected: {_bs},
                onSelectionChanged: (s) {
                  setState(() {
                    _bs = s.first;
                  });
                },
              ),
              const SizedBox(height: 16),
              FilledButton.icon(onPressed: _guardar, icon: const Icon(Icons.check), label: const Text('Aceptar')),
            ],
          ),
        ),
      ),
    );
  }
}
