import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api_client.dart';
import '../utils/validadores.dart';
import '../widgets/comunes.dart';

/// Mi empresa (extra): datos y logo que se imprimen en el PDF de las facturas.
class EmpresaScreen extends StatefulWidget {
  const EmpresaScreen({super.key});

  @override
  State<EmpresaScreen> createState() => _EmpresaScreenState();
}

class _EmpresaScreenState extends State<EmpresaScreen> {
  final _api = ApiClient.instance;
  final _form = GlobalKey<FormState>();
  final _c = {
    for (final k in ['nombre', 'nombre_comercial', 'direccion', 'telefono', 'correo', 'sitio_web'])
      k: TextEditingController(),
  };
  Map<String, dynamic>? _empresa;
  Object? _error;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _aplicar(Map<String, dynamic> e) {
    _empresa = e;
    for (final k in _c.keys) {
      _c[k]!.text = '${e[k] ?? ''}';
    }
  }

  Future<void> _cargar() async {
    try {
      final r = await _api.get('/empresa');
      if (mounted) {
        setState(() {
          _aplicar((r['empresa'] as Map).cast<String, dynamic>());
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
        });
      }
    }
  }

  Future<void> _ejecutar(Future<void> Function() fn, String ok) async {
    setState(() {
      _guardando = true;
    });
    try {
      await fn();
      if (mounted) mostrarMensaje(context, ok);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    await _ejecutar(() async {
      final r = await _api.put('/empresa', {for (final e in _c.entries) e.key: e.value.text.trim()});
      if (r['empresa'] is Map) {
        setState(() {
          _aplicar((r['empresa'] as Map).cast<String, dynamic>());
        });
      }
    }, 'Datos guardados. Se verán en los próximos PDF.');
  }

  Future<void> _subirLogo() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (x == null) return;
    await _ejecutar(() async {
      await _api.subirArchivo('/empresa/logo', campo: 'logo', rutaArchivo: x.path);
      await _cargar();
    }, 'Logo actualizado');
  }

  Future<void> _quitarLogo() => _ejecutar(() async {
    await _api.delete('/empresa/logo');
    await _cargar();
  }, 'Logo eliminado');

  @override
  Widget build(BuildContext context) {
    final e = _empresa;
    const sep = SizedBox(height: 12);
    final logo = (e?['logo_url'] ?? e?['logo_por_defecto_url']) as String?;
    return Scaffold(
      appBar: AppBar(title: const Text('Mi empresa')),
      body: _error != null && e == null
          ? VistaError(error: _error!, onReintentar: _cargar)
          : e == null
          ? const Cargando()
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: logo == null
                            ? const Icon(Icons.storefront, size: 48)
                            : Image.network(
                                logo,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => const Icon(Icons.storefront),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e['configurada'] == true
                                  ? 'Empresa configurada'
                                  : 'Sin configurar (se imprimen sus datos)',
                            ),
                            if (e['rnc_impreso'] != null) Text('RNC impreso: ${e['rnc_impreso']}'),
                            Wrap(
                              spacing: 4,
                              children: [
                                TextButton.icon(
                                  onPressed: _guardando ? null : _subirLogo,
                                  icon: const Icon(Icons.upload),
                                  label: const Text('Logo'),
                                ),
                                if (e['logo_url'] != null)
                                  TextButton(onPressed: _guardando ? null : _quitarLogo, child: const Text('Quitar')),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (e['nota'] != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${e['nota']}')),
                  sep,
                  TextFormField(
                    controller: _c['nombre'],
                    decoration: const InputDecoration(labelText: 'Razón social *'),
                    validator: (v) => (v ?? '').trim().length < 2 ? 'Mínimo 2 caracteres' : null,
                  ),
                  sep,
                  TextFormField(
                    controller: _c['nombre_comercial'],
                    decoration: const InputDecoration(labelText: 'Nombre comercial'),
                  ),
                  sep,
                  TextFormField(
                    controller: _c['direccion'],
                    decoration: const InputDecoration(labelText: 'Dirección'),
                  ),
                  sep,
                  TextFormField(
                    controller: _c['telefono'],
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Teléfono'),
                    validator: Validadores.telefono,
                  ),
                  sep,
                  TextFormField(
                    controller: _c['correo'],
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Correo'),
                    validator: Validadores.correoOpcional,
                  ),
                  sep,
                  TextFormField(
                    controller: _c['sitio_web'],
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(labelText: 'Sitio web'),
                  ),
                  const SizedBox(height: 20),
                  BotonCarga(texto: 'Guardar', icono: Icons.save_outlined, cargando: _guardando, onPressed: _guardar),
                ],
              ),
            ),
    );
  }
}
