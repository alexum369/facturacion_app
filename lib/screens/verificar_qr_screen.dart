import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/factura_service.dart';
import '../utils/formatos.dart';
import '../widgets/comunes.dart';

/// Verificar una factura escaneando el QR de su PDF o escribiendo el e-NCF (Módulo VI).
class VerificarQrScreen extends StatefulWidget {
  const VerificarQrScreen({super.key});

  @override
  State<VerificarQrScreen> createState() => _VerificarQrScreenState();
}

class _VerificarQrScreenState extends State<VerificarQrScreen> {
  final _camara = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates);
  final _ncf = TextEditingController();
  Map<String, dynamic>? _resultado;
  bool _consultando = false;
  bool _escaneando = true;

  @override
  void dispose() {
    _camara.dispose();
    _ncf.dispose();
    super.dispose();
  }

  Future<void> _verificar({String? qr, String? ncf}) async {
    if (_consultando) return;
    setState(() {
      _consultando = true;
      _escaneando = false;
    });
    await _camara.stop();
    try {
      final r = await FacturaService().verificar(qr: qr, ncf: ncf);
      if (mounted) {
        setState(() {
          _resultado = r;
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

  Future<void> _otraVez() async {
    setState(() {
      _resultado = null;
      _escaneando = true;
    });
    await _camara.start();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verificar factura')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Escanee el código QR impreso en la factura (de cualquier compañero) o escriba su e-NCF.'),
          const SizedBox(height: 12),
          if (_escaneando)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 300,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(
                      controller: _camara,
                      onDetect: (captura) {
                        final valor = captura.barcodes.firstOrNull?.rawValue;
                        if (valor != null && valor.isNotEmpty) _verificar(qr: valor);
                      },
                      errorBuilder: (context, error) => Container(
                        color: Colors.black12,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          error.errorCode == MobileScannerErrorCode.permissionDenied
                              ? 'Permita el uso de la cámara para escanear.'
                              : 'No se pudo abrir la cámara (${error.errorCode.name}).',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    Center(
                      child: Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 3),
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ncf,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'e-NCF', hintText: 'E310000000001'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: () {
                  final t = _ncf.text.trim().toUpperCase();
                  if (t.isEmpty) {
                    mostrarError(context, 'Escriba el e-NCF');
                    return;
                  }
                  FocusScope.of(context).unfocus();
                  _verificar(ncf: t);
                },
                icon: const Icon(Icons.search),
              ),
            ],
          ),
          if (_consultando)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Cargando(texto: 'Verificando…'),
            ),
          if (_resultado != null) _Resultado(_resultado!),
          if (!_escaneando) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _otraVez,
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Escanear otra'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Resultado extends StatelessWidget {
  const _Resultado(this.r);
  final Map<String, dynamic> r;

  @override
  Widget build(BuildContext context) {
    final encontrada = r['encontrada'] == true;
    final valida = r['valida'] == true;
    final color = valida ? const Color(0xFF2E7D32) : const Color(0xFFC62828);
    final coinc = (r['coincidencias'] as Map?)?.cast<String, dynamic>() ?? const {};
    final f = (r['factura'] as Map?)?.cast<String, dynamic>() ?? const {};
    const nombres = {
      'rnc_emisor': 'RNC emisor',
      'monto_total': 'Monto total',
      'codigo_seguridad': 'Código de seguridad',
      'fecha_emision': 'Fecha de emisión',
    };

    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(valida ? Icons.verified : Icons.gpp_bad, color: color, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    valida ? 'Factura válida' : (encontrada ? 'Factura NO válida' : 'Factura no encontrada'),
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
                  ),
                ),
              ],
            ),
            if (r['mensaje'] != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${r['mensaje']}')),
            if (r['ncf'] != null) Text('e-NCF: ${r['ncf']}', style: const TextStyle(fontWeight: FontWeight.w600)),
            if (r['es_mia'] == true) const Text('Esta factura la emitió usted.'),
            if (f['total'] != null) Text('Total: ${Formatos.dinero(num.tryParse('${f['total']}'))}'),
            if (coinc.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final e in coinc.entries)
                Row(
                  children: [
                    Icon(
                      e.value == true ? Icons.check : Icons.close,
                      size: 18,
                      color: e.value == true ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 6),
                    Text(nombres[e.key] ?? e.key),
                  ],
                ),
            ],
            if ((r['consulta_dgii_url'] ?? '').toString().isNotEmpty)
              TextButton.icon(
                onPressed: () =>
                    launchUrl(Uri.parse('${r['consulta_dgii_url']}'), mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Consultar en la DGII'),
              ),
          ],
        ),
      ),
    );
  }
}
