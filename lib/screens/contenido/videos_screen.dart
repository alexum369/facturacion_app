import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../models/contenido.dart';
import '../../services/contenido_service.dart';
import '../../widgets/comunes.dart';

/// Videos de facturación electrónica: miniaturas y reproducción (Módulo VII).
class VideosScreen extends StatefulWidget {
  const VideosScreen({super.key});

  @override
  State<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState extends State<VideosScreen> {
  late Future<List<Video>> _videos = ContenidoService().videos();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Videos')),
      body: FutureBuilder<List<Video>>(
        future: _videos,
        builder: (context, snap) {
          if (snap.hasError) {
            return VistaError(
              error: snap.error!,
              onReintentar: () {
                setState(() {
                  _videos = ContenidoService().videos();
                });
              },
            );
          }
          if (!snap.hasData) return const Cargando();
          final lista = snap.data!;
          if (lista.isEmpty) return const VistaVacia(icono: Icons.ondemand_video, texto: 'No hay videos.');
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: lista.length,
            itemBuilder: (context, i) {
              final v = lista[i];
              return Card(
                clipBehavior: Clip.antiAlias,
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReproductorScreen(video: v))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              v.miniaturaUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const ColoredBox(color: Colors.black26),
                            ),
                            const Center(
                              child: CircleAvatar(
                                radius: 30,
                                backgroundColor: Colors.black54,
                                child: Icon(Icons.play_arrow, color: Colors.white, size: 40),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(v.nombre, style: Theme.of(context).textTheme.titleMedium),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Reproduce el video dentro de la app con el reproductor de YouTube.
class ReproductorScreen extends StatefulWidget {
  const ReproductorScreen({super.key, required this.video});
  final Video video;

  @override
  State<ReproductorScreen> createState() => _ReproductorScreenState();
}

class _ReproductorScreenState extends State<ReproductorScreen> {
  late final _controller = YoutubePlayerController.fromVideoId(
    videoId: widget.video.codigo,
    autoPlay: true,
    params: const YoutubePlayerParams(showFullscreenButton: true, strictRelatedVideos: true),
  );

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.video.url ?? 'https://www.youtube.com/watch?v=${widget.video.codigo}';
    return Scaffold(
      appBar: AppBar(title: Text(widget.video.nombre, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: ListView(
        children: [
          YoutubePlayer(controller: _controller),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.video.nombre, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Abrir en YouTube'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
