import 'pagina.dart';

/// Noticia de facturación electrónica.
class Noticia {
  const Noticia({
    required this.id,
    required this.titulo,
    this.descripcion,
    this.imagen,
    this.fecha,
    this.url,
    this.contenido,
  });
  final String id;
  final String titulo;
  final String? descripcion;
  final String? imagen;
  final String? fecha;
  final String? url;
  final String? contenido; // solo en el detalle

  factory Noticia.fromJson(Map<String, dynamic> j) => Noticia(
    id: '${j['id']}',
    titulo: '${j['titulo'] ?? ''}',
    descripcion: j['descripcion'] as String?,
    imagen: j['imagen'] as String?,
    fecha: j['fecha'] as String?,
    url: j['url'] as String?,
    contenido: j['contenido'] as String?,
  );
}

/// Video de YouTube.
class Video {
  const Video({required this.id, required this.nombre, required this.codigo, this.miniatura, this.url});
  final String id;
  final String nombre;
  final String codigo; // id de YouTube
  final String? miniatura;
  final String? url;

  String get miniaturaUrl => miniatura ?? 'https://img.youtube.com/vi/$codigo/hqdefault.jpg';

  factory Video.fromJson(Map<String, dynamic> j) => Video(
    id: '${j['id']}',
    nombre: '${j['nombre'] ?? ''}',
    codigo: '${j['codigo_youtube'] ?? ''}',
    miniatura: j['miniatura'] as String?,
    url: j['url'] as String?,
  );
}

/// Respuesta del foro.
class Respuesta {
  const Respuesta({required this.id, required this.contenido, this.autor, this.autorFoto, this.matricula, this.creado});
  final String id;
  final String contenido;
  final String? autor;
  final String? autorFoto;
  final String? matricula;
  final String? creado;

  factory Respuesta.fromJson(Map<String, dynamic> j) => Respuesta(
    id: '${j['id']}',
    contenido: '${j['contenido'] ?? ''}',
    autor: j['autor'] as String?,
    autorFoto: j['autor_foto_url'] as String?,
    matricula: j['matricula']?.toString(),
    creado: j['creado'] as String?,
  );
}

/// Pregunta del foro (con respuestas en el detalle).
class Pregunta {
  const Pregunta({
    required this.id,
    required this.titulo,
    required this.contenido,
    this.autor,
    this.autorFoto,
    this.matricula,
    this.totalRespuestas = 0,
    this.creado,
    this.respuestas = const [],
  });

  final String id;
  final String titulo;
  final String contenido;
  final String? autor;
  final String? autorFoto;
  final String? matricula;
  final int totalRespuestas;
  final String? creado;
  final List<Respuesta> respuestas;

  factory Pregunta.fromJson(Map<String, dynamic> j) => Pregunta(
    id: '${j['id']}',
    titulo: '${j['titulo'] ?? ''}',
    contenido: '${j['contenido'] ?? ''}',
    autor: j['autor'] as String?,
    autorFoto: j['autor_foto_url'] as String?,
    matricula: j['matricula']?.toString(),
    totalRespuestas: aInt(j['total_respuestas']),
    creado: j['creado'] as String?,
    respuestas: (j['respuestas'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Respuesta.fromJson(e.cast<String, dynamic>()))
        .toList(),
  );
}
