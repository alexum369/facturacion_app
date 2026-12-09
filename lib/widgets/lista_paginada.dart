import 'dart:async';

import 'package:flutter/material.dart';

import '../models/pagina.dart';
import 'comunes.dart';

/// Lista reutilizable con: búsqueda (con espera de 400 ms), carga por páginas
/// al llegar al final, "tirar para refrescar", estado vacío y errores.
class ListaPaginada<T> extends StatefulWidget {
  const ListaPaginada({
    super.key,
    required this.cargar,
    required this.itemBuilder,
    this.conBusqueda = true,
    this.textoBusqueda = 'Buscar…',
    this.iconoVacio = Icons.inbox_outlined,
    this.textoVacio = 'No hay registros',
    this.encabezado,
  });

  final Future<Pagina<T>> Function(int pagina, String busqueda) cargar;
  final Widget Function(BuildContext context, T item, VoidCallback recargar) itemBuilder;
  final bool conBusqueda;
  final String textoBusqueda;
  final IconData iconoVacio;
  final String textoVacio;
  final Widget? encabezado;

  @override
  State<ListaPaginada<T>> createState() => ListaPaginadaState<T>();
}

class ListaPaginadaState<T> extends State<ListaPaginada<T>> {
  final _items = <T>[];
  final _scroll = ScrollController();
  final _busqueda = TextEditingController();
  Timer? _espera;
  int _pagina = 0;
  int _total = 0;
  bool _cargando = false;
  Object? _error;

  bool get _hayMas => _items.length < _total;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) _siguiente();
    });
    recargar();
  }

  @override
  void dispose() {
    _espera?.cancel();
    _scroll.dispose();
    _busqueda.dispose();
    super.dispose();
  }

  /// Vuelve a la página 1 (después de crear, editar o eliminar).
  Future<void> recargar() async {
    setState(() {
      _items.clear();
      _pagina = 0;
      _total = 0;
      _error = null;
    });
    await _siguiente(forzar: true);
  }

  Future<void> _siguiente({bool forzar = false}) async {
    if (_cargando || (!forzar && !_hayMas)) return;
    setState(() {
      _cargando = true;
    });
    try {
      final p = await widget.cargar(_pagina + 1, _busqueda.text.trim());
      if (!mounted) return;
      setState(() {
        _items.addAll(p.items);
        _total = p.total;
        _pagina = p.pagina;
        _error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _cargando = false;
        });
      }
    }
  }

  void _alBuscar(String _) {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 400), recargar);
  }

  @override
  Widget build(BuildContext context) {
    final Widget cuerpo;
    if (_items.isEmpty && _cargando) {
      cuerpo = const Cargando();
    } else if (_items.isEmpty && _error != null) {
      cuerpo = VistaError(error: _error!, onReintentar: recargar);
    } else if (_items.isEmpty) {
      cuerpo = ListView(
        children: [
          const SizedBox(height: 80),
          VistaVacia(icono: widget.iconoVacio, texto: widget.textoVacio),
        ],
      );
    } else {
      cuerpo = ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: _items.length + 1,
        itemBuilder: (context, i) {
          if (i == _items.length) {
            if (_cargando) {
              return const Padding(padding: EdgeInsets.all(16), child: Cargando());
            }
            if (_error != null) {
              return TextButton(onPressed: _siguiente, child: const Text('Error al cargar más. Reintentar'));
            }
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                '${_items.length} de $_total',
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.outline),
              ),
            );
          }
          return widget.itemBuilder(context, _items[i], recargar);
        },
      );
    }

    return Column(
      children: [
        if (widget.conBusqueda)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _busqueda,
              onChanged: _alBuscar,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: widget.textoBusqueda,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: ValueListenableBuilder(
                  valueListenable: _busqueda,
                  builder: (_, v, _) => v.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _busqueda.clear();
                            recargar();
                          },
                        ),
                ),
              ),
            ),
          ),
        ?widget.encabezado,
        Expanded(
          child: RefreshIndicator(onRefresh: recargar, child: cuerpo),
        ),
      ],
    );
  }
}
