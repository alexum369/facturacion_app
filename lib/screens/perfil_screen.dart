import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../services/auth_service.dart';
import '../state/session_controller.dart';
import '../widgets/avatar_usuario.dart';
import '../widgets/comunes.dart';
import 'auth/cambiar_clave_screen.dart';

/// Mi perfil: foto (cámara o galería), datos y cambio de contraseña (Módulos I y VI).
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  bool _subiendo = false;

  Future<void> _cambiarFoto() async {
    final tieneFoto = context.read<SessionController>().usuario?.fotoUrl != null;
    final opcion = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(ctx, 'camara'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(ctx, 'galeria'),
            ),
            if (tieneFoto)
              ListTile(
                leading: Icon(Icons.delete_outline, color: Theme.of(ctx).colorScheme.error),
                title: const Text('Quitar foto'),
                onTap: () => Navigator.pop(ctx, 'quitar'),
              ),
          ],
        ),
      ),
    );
    if (opcion == null || !mounted) return;

    final sesion = context.read<SessionController>();
    final auth = AuthService();
    String? ruta;
    if (opcion != 'quitar') {
      final x = await ImagePicker().pickImage(
        source: opcion == 'camara' ? ImageSource.camera : ImageSource.gallery,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (x == null) return;
      ruta = x.path;
    }

    setState(() {
      _subiendo = true;
    });
    try {
      if (ruta == null) {
        await auth.eliminarFoto();
        await sesion.actualizarFoto(null);
      } else {
        final url = await auth.subirFoto(ruta);
        await sesion.actualizarFoto(url);
      }
      if (mounted) mostrarMensaje(context, ruta == null ? 'Foto eliminada' : 'Foto actualizada');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) {
        setState(() {
          _subiendo = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = context.watch<SessionController>().usuario;
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Stack(
              children: [
                GestureDetector(
                  onTap: _subiendo ? null : _cambiarFoto,
                  child: AvatarUsuario(usuario: u, radio: 64),
                ),
                if (_subiendo) const Positioned.fill(child: Center(child: CircularProgressIndicator())),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: IconButton.filled(
                    tooltip: 'Cambiar foto',
                    onPressed: _subiendo ? null : _cambiarFoto,
                    icon: const Icon(Icons.photo_camera),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(u?.nombreCompleto ?? '', textAlign: TextAlign.center, style: t.textTheme.headlineSmall),
          Text(u?.correo ?? '', textAlign: TextAlign.center),
          const SizedBox(height: 24),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('Matrícula'),
                  subtitle: Text(u?.matricula ?? AppConfig.matricula),
                ),
                ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: const Text('Correo'),
                  subtitle: Text(u?.correo ?? ''),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_reset),
              title: const Text('Cambiar contraseña'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CambiarClaveScreen())),
            ),
          ),
        ],
      ),
    );
  }
}
