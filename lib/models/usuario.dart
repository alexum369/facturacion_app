/// Usuario de la app (pertenece a la matrícula del capitán).
class Usuario {
  const Usuario({
    required this.id,
    required this.correo,
    required this.nombre,
    required this.apellido,
    this.matricula,
    this.fotoUrl,
  });

  final String id;
  final String correo;
  final String nombre;
  final String apellido;
  final String? matricula;
  final String? fotoUrl;

  String get nombreCompleto => '$nombre $apellido'.trim();
  String get iniciales =>
      '${nombre.isNotEmpty ? nombre[0] : ''}${apellido.isNotEmpty ? apellido[0] : ''}'.toUpperCase();

  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
    id: '${j['id'] ?? ''}',
    correo: j['correo'] ?? '',
    nombre: j['nombre'] ?? '',
    apellido: j['apellido'] ?? '',
    matricula: j['matricula']?.toString(),
    fotoUrl: j['foto_url'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'correo': correo,
    'nombre': nombre,
    'apellido': apellido,
    'matricula': matricula,
    'foto_url': fotoUrl,
  };

  Usuario copyWith({String? fotoUrl, bool borrarFoto = false}) => Usuario(
    id: id,
    correo: correo,
    nombre: nombre,
    apellido: apellido,
    matricula: matricula,
    fotoUrl: borrarFoto ? null : (fotoUrl ?? this.fotoUrl),
  );
}
