import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../models/contenido.dart';
import '../../services/contenido_service.dart';
import '../../utils/formatos.dart';
import '../../utils/validadores.dart';
import '../../widgets/comunes.dart';
import '../../widgets/lista_paginada.dart';

/// Foro de la comunidad: ver, preguntar y responder (Módulo VII).
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
class ForoScreen extends StatefulWidget {
  const ForoScreen({super.key});

  @override
  State<ForoScreen> createState() => _ForoScreenState();
}

class _ForoScreenState extends State<ForoScreen> {
  final _svc = ContenidoService();
  final _lista = GlobalKey<ListaPaginadaState<Pregunta>>();
  bool _soloMias = false;

  Future<void> _preguntar() async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const NuevaPreguntaScreen()));
    if (ok == true) _lista.currentState?.recargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Foro')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _preguntar,
        icon: const Icon(Icons.help_outline),
        label: const Text('Preguntar'),
      ),
      body: ListaPaginada<Pregunta>(
        key: _lista,
        textoBusqueda: 'Buscar en el foro…',
        iconoVacio: Icons.forum_outlined,
        textoVacio: 'No hay preguntas todavía. ¡Haga la primera!',
        encabezado: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Todos')),
              ButtonSegment(value: true, label: Text('Mi matrícula')),
            ],
            selected: {_soloMias},
            showSelectedIcon: false,
            onSelectionChanged: (s) {
              setState(() {
                _soloMias = s.first;
              });
              _lista.currentState?.recargar();
            },
          ),
        ),
        cargar: (pagina, q) => _svc.preguntas(pagina: pagina, buscar: q, soloMias: _soloMias),
        itemBuilder: (context, p, recargar) => Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: ListTile(
            leading: _Avatar(p.autor, p.autorFoto),
            title: Text(p.titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              '${p.contenido}\n${p.autor ?? 'Anónimo'} · ${Formatos.fechaHora(p.creado)}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            isThreeLine: true,
            trailing: Badge(
              label: Text('${p.totalRespuestas}'),
              isLabelVisible: p.totalRespuestas > 0,
              child: const Icon(Icons.chat_bubble_outline),
            ),
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => PreguntaScreen(id: p.id)));
              recargar();
            },
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar(this.nombre, this.foto, {this.radio = 20});
  final String? nombre;
  final String? foto;
  final double radio;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radio,
    foregroundImage: foto != null ? NetworkImage(foto!) : null,
    child: Text((nombre ?? '?').trim().isEmpty ? '?' : nombre!.trim()[0].toUpperCase()),
  );
}

class NuevaPreguntaScreen extends StatefulWidget {
  const NuevaPreguntaScreen({super.key});

  @override
  State<NuevaPreguntaScreen> createState() => _NuevaPreguntaScreenState();
}

class _NuevaPreguntaScreenState extends State<NuevaPreguntaScreen> {
  final _form = GlobalKey<FormState>();
  final _titulo = TextEditingController();
  final _contenido = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _titulo.dispose();
    _contenido.dispose();
    super.dispose();
  }

  Future<void> _publicar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
    });
    try {
      await ContenidoService().preguntar(_titulo.text.trim(), _contenido.text.trim());
      if (!mounted) return;
      mostrarMensaje(context, 'Pregunta publicada');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) {
        setState(() {
          _enviando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva pregunta')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titulo,
              maxLength: 150,
              decoration: const InputDecoration(
                labelText: 'Título *',
                hintText: '¿Qué diferencia hay entre e-CF 31 y 32?',
              ),
              validator: (v) => Validadores.requerido(v, 'El título'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _contenido,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Detalle *', alignLabelWithHint: true),
              validator: (v) => Validadores.requerido(v, 'El detalle'),
            ),
            const SizedBox(height: 20),
            BotonCarga(texto: 'Publicar', icono: Icons.send, cargando: _enviando, onPressed: _publicar),
          ],
        ),
      ),
    );
  }
}

class PreguntaScreen extends StatefulWidget {
  const PreguntaScreen({super.key, required this.id});
  final String id;

  @override
  State<PreguntaScreen> createState() => _PreguntaScreenState();
}

class _PreguntaScreenState extends State<PreguntaScreen> {
  final _respuesta = TextEditingController();
  Pregunta? _p;
  Object? _error;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _respuesta.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final p = await ContenidoService().pregunta(widget.id);
      if (mounted) {
        setState(() {
          _p = p;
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

  Future<void> _responder() async {
    final texto = _respuesta.text.trim();
    if (texto.isEmpty) {
      mostrarError(context, 'Escriba su respuesta');
      return;
    }
    setState(() {
      _enviando = true;
    });
    try {
      await ContenidoService().responder(widget.id, texto);
      _respuesta.clear();
      if (mounted) FocusScope.of(context).unfocus();
      await _cargar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) {
        setState(() {
          _enviando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Pregunta')),
      body: _error != null && p == null
          ? VistaError(error: _error!, onReintentar: _cargar)
          : p == null
          ? const Cargando()
          : Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _cargar,
                    child: ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    _Avatar(p.autor, p.autorFoto),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        '${p.autor ?? 'Anónimo'}${p.matricula != null ? ' · ${p.matricula}' : ''}\n${Formatos.fechaHora(p.creado)}',
                                        style: t.textTheme.bodySmall,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(p.titulo, style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 6),
                                SelectableText(p.contenido, style: const TextStyle(fontSize: 15, height: 1.4)),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
                          child: Text('${p.respuestas.length} respuestas', style: t.textTheme.titleMedium),
                        ),
                        for (final r in p.respuestas)
                          Card(
                            color: r.matricula == AppConfig.matricula
                                ? t.colorScheme.primaryContainer.withValues(alpha: 0.4)
                                : null,
                            child: ListTile(
                              leading: _Avatar(r.autor, r.autorFoto, radio: 18),
                              title: Text(r.contenido),
                              subtitle: Text('${r.autor ?? 'Anónimo'} · ${Formatos.fechaHora(r.creado)}'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _respuesta,
                            minLines: 1,
                            maxLines: 4,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(hintText: 'Escriba una respuesta…'),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filled(
                          onPressed: _enviando ? null : _responder,
                          icon: _enviando
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.send),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
