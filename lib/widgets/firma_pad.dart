import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

/// Pantalla para que el cliente firme con el dedo. Devuelve la ruta de un PNG
/// con fondo transparente (el API conserva la transparencia de las firmas).
class FirmaScreen extends StatefulWidget {
  const FirmaScreen({super.key});

  @override
  State<FirmaScreen> createState() => _FirmaScreenState();
}

class _FirmaScreenState extends State<FirmaScreen> {
  final _trazos = <List<Offset>>[];
  Size _tamano = Size.zero;
  bool _guardando = false;

  Future<void> _guardar() async {
    if (_trazos.isEmpty) return;
    setState(() {
      _guardando = true;
    });
    final grabador = ui.PictureRecorder();
    final canvas = Canvas(grabador);
    _FirmaPainter(_trazos, Colors.black).paint(canvas, _tamano);
    final img = await grabador.endRecording().toImage(_tamano.width.ceil(), _tamano.height.ceil());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/firma_${DateTime.now().millisecondsSinceEpoch}.png');
    await f.writeAsBytes(png!.buffer.asUint8List(), flush: true);
    if (mounted) Navigator.pop(context, f.path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firma del cliente'),
        actions: [
          IconButton(
            tooltip: 'Borrar',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () {
              setState(() {
                _trazos.clear();
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const Padding(padding: EdgeInsets.all(12), child: Text('Firme dentro del recuadro')),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Theme.of(context).colorScheme.outline),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: LayoutBuilder(
                  builder: (context, c) {
                    _tamano = Size(c.maxWidth, c.maxHeight);
                    return GestureDetector(
                      onPanStart: (d) {
                        setState(() {
                          _trazos.add([d.localPosition]);
                        });
                      },
                      onPanUpdate: (d) {
                        setState(() {
                          _trazos.last.add(d.localPosition);
                        });
                      },
                      child: CustomPaint(painter: _FirmaPainter(_trazos, Colors.black), size: Size.infinite),
                    );
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: _trazos.isEmpty || _guardando ? null : _guardar,
              icon: const Icon(Icons.check),
              label: const Text('Usar esta firma'),
            ),
          ),
        ],
      ),
    );
  }
}

class _FirmaPainter extends CustomPainter {
  _FirmaPainter(this.trazos, this.color);
  final List<List<Offset>> trazos;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final t in trazos) {
      if (t.length == 1) {
        canvas.drawCircle(t.first, 1.8, p..style = PaintingStyle.fill);
        p.style = PaintingStyle.stroke;
        continue;
      }
      final path = Path()..moveTo(t.first.dx, t.first.dy);
      for (final o in t.skip(1)) {
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _FirmaPainter old) => true;
}
