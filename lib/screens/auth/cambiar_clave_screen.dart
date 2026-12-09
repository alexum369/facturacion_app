import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/session_controller.dart';
import '../../utils/validadores.dart';
import '../../widgets/comunes.dart';

/// Cambiar clave. Si [obligatorio] es true (sesión abierta con clave temporal)
/// no pide la clave actual y no deja salir sin cambiarla.
class CambiarClaveScreen extends StatefulWidget {
  const CambiarClaveScreen({super.key, this.obligatorio = false});
  final bool obligatorio;

  @override
  State<CambiarClaveScreen> createState() => _CambiarClaveScreenState();
}

class _CambiarClaveScreenState extends State<CambiarClaveScreen> {
  final _form = GlobalKey<FormState>();
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _confirmar = TextEditingController();
  bool _cargando = false;

  @override
  void dispose() {
    _actual.dispose();
    _nueva.dispose();
    _confirmar.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _cargando = true;
    });
    try {
      final msg = await context.read<SessionController>().cambiarClave(
        actual: widget.obligatorio ? null : _actual.text,
        nueva: _nueva.text,
      );
      if (!mounted) return;
      mostrarMensaje(context, msg);
      if (!widget.obligatorio) Navigator.pop(context);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) {
        setState(() {
          _cargando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cambiar clave'),
        automaticallyImplyLeading: !widget.obligatorio,
        actions: [
          if (widget.obligatorio)
            TextButton(
              onPressed: () => context.read<SessionController>().logout(),
              child: const Text('Salir', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.obligatorio)
              Card(
                color: Theme.of(context).colorScheme.tertiaryContainer,
                child: const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Entró con una clave temporal'),
                  subtitle: Text('Por seguridad debe crear una clave nueva para continuar.'),
                ),
              )
            else
              TextFormField(
                controller: _actual,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Clave actual', prefixIcon: Icon(Icons.lock_outline)),
                validator: (v) => Validadores.requerido(v, 'La clave actual'),
              ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _nueva,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Clave nueva (mín. 6)', prefixIcon: Icon(Icons.lock)),
              validator: (v) {
                final e = Validadores.clave(v);
                if (e != null) return e;
                if (!widget.obligatorio && v == _actual.text) return 'Debe ser distinta de la actual';
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirmar,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirmar clave nueva', prefixIcon: Icon(Icons.lock)),
              validator: (v) => v != _nueva.text ? 'Las claves no coinciden' : null,
            ),
            const SizedBox(height: 24),
            BotonCarga(texto: 'Guardar clave', icono: Icons.save, cargando: _cargando, onPressed: _guardar),
          ],
        ),
      ),
    );
  }
}
