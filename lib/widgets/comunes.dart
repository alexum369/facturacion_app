import 'package:flutter/material.dart';

import '../core/api_exception.dart';

/// Muestra un error del API de forma clara (SnackBar rojo).
void mostrarError(BuildContext context, Object error) {
  final msg = error is ApiException ? error.mensaje : 'Error inesperado: $error';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: error is ApiException && error.esLimite ? 6 : 4),
      ),
    );
}

void mostrarMensaje(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
}

/// Diálogo de confirmación (eliminar, cerrar sesión...).
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  String aceptar = 'Aceptar',
  bool peligroso = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: Text(mensaje),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(
          style: peligroso
              ? FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error, minimumSize: const Size(0, 40))
              : FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(aceptar),
        ),
      ],
    ),
  );
  return r == true;
}

/// Indicador de carga centrado.
class Cargando extends StatelessWidget {
  const Cargando({super.key, this.texto});
  final String? texto;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        if (texto != null) ...[const SizedBox(height: 12), Text(texto!)],
      ],
    ),
  );
}

/// Vista de error con botón "Reintentar".
class VistaError extends StatelessWidget {
  const VistaError({super.key, required this.error, this.onReintentar});
  final Object error;
  final VoidCallback? onReintentar;

  @override
  Widget build(BuildContext context) {
    final msg = error is ApiException ? (error as ApiException).mensaje : '$error';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 56, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(msg, textAlign: TextAlign.center),
            if (onReintentar != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(160, 44)),
                onPressed: onReintentar,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Estado vacío (lista sin datos).
class VistaVacia extends StatelessWidget {
  const VistaVacia({super.key, required this.icono, required this.texto});
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 64, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(texto, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

/// Botón principal que muestra un spinner mientras [cargando].
class BotonCarga extends StatelessWidget {
  const BotonCarga({super.key, required this.texto, required this.onPressed, this.cargando = false, this.icono});

  final String texto;
  final VoidCallback? onPressed;
  final bool cargando;
  final IconData? icono;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: cargando ? null : onPressed,
    icon: cargando
        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
        : Icon(icono ?? Icons.check),
    label: Text(texto),
  );
}
