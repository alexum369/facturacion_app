import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../state/session_controller.dart';
import '../../utils/validadores.dart';
import '../../widgets/comunes.dart';
import 'recuperar_clave_screen.dart';
import 'registro_screen.dart';

/// Inicio de sesión. Antes del login el API recibe la matrícula en Authorization.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.correoInicial});
  final String? correoInicial;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  late final _correo = TextEditingController(text: widget.correoInicial);
  final _clave = TextEditingController();
  bool _cargando = false;
  bool _verClave = false;

  @override
  void dispose() {
    _correo.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _cargando = true;
    });
    try {
      await context.read<SessionController>().login(_correo.text.trim(), _clave.text);
      // SessionController cambia la pantalla raíz automáticamente.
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

  Future<void> _irA(Widget pantalla) async {
    final correo = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => pantalla));
    // Registro/recuperar devuelven el correo para dejarlo escrito.
    if (correo != null) {
      setState(() {
        _correo.text = correo;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Image.asset('assets/icono/icono.png', height: 110),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppConfig.nombreApp,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800, color: cs.primary),
                  ),
                  Text(
                    'Facturación electrónica · DGII TesteCF',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 28),
                  TextFormField(
                    controller: _correo,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Correo', prefixIcon: Icon(Icons.email_outlined)),
                    validator: Validadores.correo,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _clave,
                    obscureText: !_verClave,
                    autofillHints: const [AutofillHints.password],
                    onFieldSubmitted: (_) => _entrar(),
                    decoration: InputDecoration(
                      labelText: 'Clave',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_verClave ? Icons.visibility_off : Icons.visibility),
                        onPressed: () {
                          setState(() {
                            _verClave = !_verClave;
                          });
                        },
                      ),
                    ),
                    validator: (v) => Validadores.requerido(v, 'La clave'),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => _irA(const RecuperarClaveScreen()),
                      child: const Text('¿Olvidó su clave?'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  BotonCarga(texto: 'Iniciar sesión', icono: Icons.login, cargando: _cargando, onPressed: _entrar),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _irA(const RegistroScreen()),
                    icon: const Icon(Icons.person_add_alt_1),
                    label: const Text('Crear cuenta'),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Matrícula: ${AppConfig.matricula}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cs.outline, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
