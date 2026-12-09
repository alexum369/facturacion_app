import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../utils/validadores.dart';
import '../../widgets/comunes.dart';

/// Registro de usuario (POST /usuarios con la matrícula).
class RegistroScreen extends StatefulWidget {
  const RegistroScreen({super.key});

  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _apellido = TextEditingController();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  final _confirmar = TextEditingController();
  bool _cargando = false;

  @override
  void dispose() {
    for (final c in [_nombre, _apellido, _correo, _clave, _confirmar]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _registrar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _cargando = true;
    });
    try {
      final msg = await AuthService().registrar(
        correo: _correo.text.trim(),
        nombre: _nombre.text.trim(),
        apellido: _apellido.text.trim(),
        clave: _clave.text,
      );
      if (!mounted) return;
      mostrarMensaje(context, '$msg Ya puede iniciar sesión.');
      Navigator.pop(context, _correo.text.trim());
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
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre', prefixIcon: Icon(Icons.badge_outlined)),
              validator: (v) => Validadores.requerido(v, 'El nombre'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _apellido,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Apellido', prefixIcon: Icon(Icons.badge)),
              validator: (v) => Validadores.requerido(v, 'El apellido'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _correo,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Correo', prefixIcon: Icon(Icons.email_outlined)),
              validator: Validadores.correo,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _clave,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Clave (mín. 6)', prefixIcon: Icon(Icons.lock_outline)),
              validator: Validadores.clave,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirmar,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirmar clave', prefixIcon: Icon(Icons.lock)),
              validator: (v) => v != _clave.text ? 'Las claves no coinciden' : null,
            ),
            const SizedBox(height: 24),
            BotonCarga(texto: 'Registrarme', icono: Icons.person_add_alt_1, cargando: _cargando, onPressed: _registrar),
          ],
        ),
      ),
    );
  }
}
