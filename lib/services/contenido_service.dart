import '../core/api_client.dart';
import '../models/contenido.dart';
import '../models/pagina.dart';

/// Noticias, videos y foro (Módulo VII).
class ContenidoService {
  final _api = ApiClient.instance;

  Future<Pagina<Noticia>> noticias({int pagina = 1}) async {
    final r = await _api.get('/noticias', query: {'pagina': pagina, 'por_pagina': 10});
    return Pagina.desdeJson(r, 'noticias', Noticia.fromJson);
  }

  Future<Noticia> noticia(String id) async {
    final r = await _api.get('/noticias/$id');
    return Noticia.fromJson(r['noticia'] as Map<String, dynamic>);
  }

  Future<List<Video>> videos() async {
    final r = await _api.get('/videos');
    return (r['videos'] as List? ?? const []).cast<Map<String, dynamic>>().map(Video.fromJson).toList();
  }

  /// [soloMias] = alcance "matricula" (preguntas de mi app).
  Future<Pagina<Pregunta>> preguntas({int pagina = 1, String? buscar, bool soloMias = false}) async {
    final r = await _api.get(
      '/foro/preguntas',
      query: {'pagina': pagina, 'buscar': buscar, 'alcance': soloMias ? 'matricula' : null},
    );
    return Pagina.desdeJson(r, 'preguntas', Pregunta.fromJson);
  }

  Future<Pregunta> pregunta(String id) async {
    final r = await _api.get('/foro/preguntas/$id');
    return Pregunta.fromJson(r['pregunta'] as Map<String, dynamic>);
  }

  Future<void> preguntar(String titulo, String contenido) =>
      _api.post('/foro/preguntas', {'titulo': titulo, 'contenido': contenido});

  Future<void> responder(String id, String contenido) =>
      _api.post('/foro/preguntas/$id/respuestas', {'contenido': contenido});
}
