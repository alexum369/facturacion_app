import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/auth_service.dart';
import '../../utils/validadores.dart';
import '../../widgets/comunes.dart';

/// Recuperar clave: el API devuelve una clave temporal (1 h, un solo uso)
/// que se muestra aquí. Al entrar con ella, la app obliga a cambiarla.
class RecuperarClaveScreen extends StatefulWidget {
  const RecuperarClaveScreen({super.key});

  @override
  State<RecuperarClaveScreen> createState() => _RecuperarClaveScreenState();
}

class _RecuperarClaveScreenState extends State<RecuperarClaveScreen> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  bool _cargando = false;
  String? _temporal;

  @override
  void dispose() {
    _correo.dispose();
    super.dispose();
  }

  Future<void> _recuperar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _cargando = true;
    });
    try {
      final t = await AuthService().recuperarClave(_correo.text.trim());
      setState(() {
        _temporal = t;
      });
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
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Recuperar clave')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Escriba el correo de su cuenta. Se generará una clave temporal válida por 1 hora.'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _correo,
              enabled: _temporal == null,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Correo', prefixIcon: Icon(Icons.email_outlined)),
              validator: Validadores.correo,
            ),
            const SizedBox(height: 20),
            if (_temporal == null)
              BotonCarga(texto: 'Generar clave temporal', icono: Icons.key, cargando: _cargando, onPressed: _recuperar)
            else ...[
              Card(
                color: cs.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Text('Su clave temporal es:'),
                      const SizedBox(height: 8),
                      SelectableText(
                        _temporal!,
                        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 2),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _temporal!));
                          mostrarMensaje(context, 'Clave copiada');
                        },
                        icon: const Icon(Icons.copy),
                        label: const Text('Copiar'),
                      ),
                      const Text(
                        'Inicie sesión con ella: la app le pedirá crear una clave nueva.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, _correo.text.trim()),
                icon: const Icon(Icons.login),
                label: const Text('Ir a iniciar sesión'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
