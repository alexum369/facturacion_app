import 'dart:async';

import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/api_exception.dart';
import '../../models/factura.dart';
import '../../services/factura_service.dart';
import '../../utils/formatos.dart';
import 'factura_detalle_screen.dart';
import 'nueva_factura_screen.dart';

/// Respuesta de la DGII tras emitir. Si queda "enviado", consulta
/// GET /facturas/{id}/estado cada 3 s hasta que el estado sea final.
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
class EstadoEmisionScreen extends StatefulWidget {
  const EstadoEmisionScreen({super.key, required this.factura});
  final Factura factura;

  @override
  State<EstadoEmisionScreen> createState() => _EstadoEmisionScreenState();
}

class _EstadoEmisionScreenState extends State<EstadoEmisionScreen> {
  final _servicio = FacturaService();
  late Factura _f = widget.factura;
  RespuestaEstado? _ultima;
  Timer? _timer;
  int _consultas = 0;
  bool _consultando = false;
  String? _aviso;

  bool get _final => _ultima?.esFinal ?? EstadoDgii.esFinal(_f.estado);
  bool get _agotado => !_final && _consultas >= AppConfig.maxConsultasEstado;

  @override
  void initState() {
    super.initState();
    if (!_final) _programar(AppConfig.intervaloEstado);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _programar(Duration espera) {
    _timer?.cancel();
    _timer = Timer(espera, _consultar);
  }

  Future<void> _consultar() async {
    if (!mounted || _consultando) return;
    setState(() {
      _consultando = true;
      _aviso = null;
    });
    var espera = AppConfig.intervaloEstado;
    try {
      final r = await _servicio.estado(_f.id);
      _consultas++;
      if (!mounted) return;
      setState(() {
        _ultima = r;
        _f = _f.conEstado(r.estado, r.mensaje);
      });
    } on ApiException catch (e) {
      _consultas++;
      if (!mounted) return;
      // 429: respeta el tiempo que pide el servidor, sin bucles agresivos.
      if (e.esLimite) espera = Duration(seconds: e.reintentarEn ?? 30);
      setState(() {
        _aviso = e.mensaje;
      });
    } finally {
      if (mounted) {
        setState(() {
          _consultando = false;
        });
        if (!_final && !_agotado) _programar(espera);
      }
    }
  }

  void _reintentarManual() {
    _consultas = 0;
    _consultar();
  }

  @override
  Widget build(BuildContext context) {
    final color = EstadoDgii.color(_f.estado);
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Respuesta de la DGII')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 8),
          Center(
            child: _final
                ? Icon(EstadoDgii.icono(_f.estado), size: 96, color: color)
                : const SizedBox(width: 80, height: 80, child: CircularProgressIndicator(strokeWidth: 6)),
          ),
          const SizedBox(height: 16),
          Text(
            _ultima?.nombre ?? EstadoDgii.nombre(_f.estado),
            textAlign: TextAlign.center,
            style: tema.textTheme.headlineSmall?.copyWith(color: color, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            _final
                ? 'Estado final'
                : (_agotado
                      ? 'La DGII aún no responde. Puede consultar más tarde desde "Mis facturas".'
                      : 'Consultando el estado en la DGII cada ${AppConfig.intervaloEstado.inSeconds} s… ($_consultas)'),
            textAlign: TextAlign.center,
          ),
          if (_aviso != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _aviso!,
                textAlign: TextAlign.center,
                style: TextStyle(color: tema.colorScheme.error),
              ),
            ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Dato('e-NCF', _f.ncf, grande: true),
                  _Dato('Tipo', '${_f.tipoEcf} · ${_f.nombreTipo}'),
                  _Dato('Cliente', _f.receptorTexto),
                  if ((_f.rncReceptor ?? '').isNotEmpty) _Dato('RNC', _f.rncReceptor!),
                  _Dato('Fecha', Formatos.fecha(_f.fechaEmision ?? _f.creado)),
                  _Dato('Total', Formatos.dinero(_f.total), grande: true),
                  if ((_f.trackId ?? '').isNotEmpty) _Dato('TrackId', _f.trackId!),
                ],
              ),
            ),
          ),
          if ((_f.mensajeDgii ?? '').isNotEmpty || (_ultima?.sugerencia ?? '').isNotEmpty)
            Card(
              color: color.withValues(alpha: 0.08),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Mensaje de la DGII', style: TextStyle(fontWeight: FontWeight.bold)),
                    if ((_f.mensajeDgii ?? '').isNotEmpty) Text(_f.mensajeDgii!),
                    if ((_ultima?.sugerencia ?? '').isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text('Sugerencia: ${_ultima!.sugerencia}', style: tema.textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 20),
          if (_agotado) ...[
            OutlinedButton.icon(
              onPressed: _consultando ? null : _reintentarManual,
              icon: const Icon(Icons.refresh),
              label: const Text('Consultar de nuevo'),
            ),
            const SizedBox(height: 12),
          ],
          FilledButton.icon(
            onPressed: () {
              _timer?.cancel();
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => FacturaDetalleScreen(id: _f.id)));
            },
            icon: const Icon(Icons.receipt_long),
            label: const Text('Ver factura (PDF, compartir)'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              _timer?.cancel();
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const NuevaFacturaScreen()));
            },
            icon: const Icon(Icons.add),
            label: const Text('Emitir otra factura'),
          ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.etiqueta, this.valor, {this.grande = false});
  final String etiqueta;
  final String valor;
  final bool grande;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(etiqueta, style: TextStyle(color: Theme.of(context).colorScheme.outline)),
        ),
        Expanded(
          child: SelectableText(
            valor,
            style: grande ? const TextStyle(fontSize: 17, fontWeight: FontWeight.bold) : null,
          ),
        ),
      ],
    ),
  );
}
