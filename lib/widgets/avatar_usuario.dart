import 'package:flutter/material.dart';

import '../models/usuario.dart';

/// Foto de perfil del usuario o sus iniciales.
class AvatarUsuario extends StatelessWidget {
  const AvatarUsuario({super.key, required this.usuario, this.radio = 28});
  final Usuario? usuario;
  final double radio;

  @override
  Widget build(BuildContext context) {
    final url = usuario?.fotoUrl;
    final cs = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: radio,
      backgroundColor: cs.primaryContainer,
      foregroundImage: url != null ? NetworkImage(url) : null,
      child: Text(
        usuario?.iniciales ?? '?',
        style: TextStyle(fontSize: radio * 0.7, fontWeight: FontWeight.w700, color: cs.onPrimaryContainer),
      ),
    );
  }
}
