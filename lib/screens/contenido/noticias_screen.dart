import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/contenido.dart';
import '../../services/contenido_service.dart';
import '../../utils/formatos.dart';
import '../../widgets/comunes.dart';
import '../../widgets/lista_paginada.dart';

/// Noticias de facturación electrónica: listado y detalle (Módulo VII).
class NoticiasScreen extends StatelessWidget {
  const NoticiasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = ContenidoService();
    return Scaffold(
      appBar: AppBar(title: const Text('Noticias')),
      body: ListaPaginada<Noticia>(
        conBusqueda: false,
        iconoVacio: Icons.newspaper,
        textoVacio: 'No hay noticias.',
        cargar: (pagina, _) => svc.noticias(pagina: pagina),
        itemBuilder: (context, n, _) => Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NoticiaDetalleScreen(resumen: n))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if ((n.imagen ?? '').isNotEmpty) AspectRatio(aspectRatio: 16 / 9, child: _Imagen(n.imagen!)),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.titulo,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      if (n.fecha != null) Text(Formatos.fecha(n.fecha), style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 4),
                      Text(n.descripcion ?? '', maxLines: 3, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NoticiaDetalleScreen extends StatefulWidget {
  const NoticiaDetalleScreen({super.key, required this.resumen});
  final Noticia resumen;

  @override
  State<NoticiaDetalleScreen> createState() => _NoticiaDetalleScreenState();
}

class _NoticiaDetalleScreenState extends State<NoticiaDetalleScreen> {
  Noticia? _n;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _error = null;
    });
    try {
      final n = await ContenidoService().noticia(widget.resumen.id);
      if (mounted) {
        setState(() {
          _n = n;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _n ?? widget.resumen;
    final url = n.url ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Noticia'),
        actions: [
          if (url.isNotEmpty)
            IconButton(
              tooltip: 'Compartir',
              icon: const Icon(Icons.share),
              onPressed: () => SharePlus.instance.share(ShareParams(text: '${n.titulo}\n$url')),
            ),
        ],
      ),
      body: ListView(
        children: [
          if ((n.imagen ?? '').isNotEmpty) AspectRatio(aspectRatio: 16 / 9, child: _Imagen(n.imagen!)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n.titulo, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                if (n.fecha != null) Text(Formatos.fecha(n.fecha), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                if (_error != null)
                  VistaError(error: _error!, onReintentar: _cargar)
                else if (_n == null)
                  const Padding(padding: EdgeInsets.all(24), child: Cargando())
                else
                  SelectableText(
                    (n.contenido ?? '').isNotEmpty ? n.contenido! : (n.descripcion ?? ''),
                    style: const TextStyle(fontSize: 16, height: 1.5),
                  ),
                if (url.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Ver en la fuente'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Imagen extends StatelessWidget {
  const _Imagen(this.url);
  final String url;

  @override
  Widget build(BuildContext context) => Image.network(
    url,
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Icon(Icons.image_not_supported_outlined, size: 40),
    ),
  );
}
