import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:share_plus/share_plus.dart';

import '../../widgets/comunes.dart';

/// Visor de PDF dentro de la app (extra) con opción de compartir el archivo.
class PdfScreen extends StatefulWidget {
  const PdfScreen({super.key, required this.titulo, required this.cargar, this.nombreArchivo = 'factura.pdf'});

  final String titulo;
  final Future<Uint8List> Function() cargar;
  final String nombreArchivo;

  @override
  State<PdfScreen> createState() => _PdfScreenState();
}

class _PdfScreenState extends State<PdfScreen> {
  PdfControllerPinch? _controller;
  Uint8List? _bytes;
  Object? _error;
  int _pagina = 1;
  int _paginas = 0;

  @override
  void initState() {
    super.initState();
    _descargar();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _descargar() async {
    setState(() {
      _error = null;
      _bytes = null;
    });
    try {
      final b = await widget.cargar();
      if (!mounted) return;
      _controller?.dispose();
      setState(() {
        _bytes = b;
        _controller = PdfControllerPinch(document: PdfDocument.openData(b));
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
        });
      }
    }
  }

  Future<void> _compartirArchivo() async {
    final b = _bytes;
    if (b == null) return;
    try {
      final dir = await getTemporaryDirectory();
      final archivo = File('${dir.path}/${widget.nombreArchivo}');
      await archivo.writeAsBytes(b, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(archivo.path, mimeType: 'application/pdf')],
          subject: widget.titulo,
        ),
      );
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titulo),
        actions: [
          if (_paginas > 1)
            Center(
              child: Padding(padding: const EdgeInsets.only(right: 8), child: Text('$_pagina/$_paginas')),
            ),
          IconButton(
            tooltip: 'Compartir PDF',
            icon: const Icon(Icons.share),
            onPressed: _bytes == null ? null : _compartirArchivo,
          ),
        ],
      ),
      body: _error != null
          ? VistaError(error: _error!, onReintentar: _descargar)
          : _controller == null
          ? const Cargando(texto: 'Descargando PDF…')
          : PdfViewPinch(
              controller: _controller!,
              onDocumentLoaded: (d) {
                setState(() {
                  _paginas = d.pagesCount;
                });
              },
              onPageChanged: (p) {
                setState(() {
                  _pagina = p;
                });
              },
            ),
    );
  }
}
