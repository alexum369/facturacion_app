import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../models/pagina.dart';
import '../utils/formatos.dart';
import '../widgets/comunes.dart';

/// Tasas de cambio contra el peso dominicano y conversor (extra).
class TasasScreen extends StatefulWidget {
  const TasasScreen({super.key});

  @override
  State<TasasScreen> createState() => _TasasScreenState();
}

class _TasasScreenState extends State<TasasScreen> {
  final _monto = TextEditingController(text: '100');
  Map<String, dynamic>? _datos;
  Object? _error;
  String _de = 'USD';
  bool _haciaPesos = true;

  static const _principales = ['USD', 'EUR', 'GBP', 'CAD', 'MXN', 'COP', 'JPY', 'CHF', 'CNY', 'BRL'];

  @override
  void initState() {
    super.initState();
    _cargar();
    _monto.addListener(() {
      setState(() {}); // recalcula localmente, sin llamar al API en cada tecla
    });
  }

  @override
  void dispose() {
    _monto.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _error = null;
    });
    try {
      final r = await ApiClient.instance.get('/tasas');
      if (mounted) {
        setState(() {
          _datos = r;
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

  @override
  Widget build(BuildContext context) {
    final d = _datos;
    return Scaffold(
      appBar: AppBar(title: const Text('Tasas de cambio')),
      body: _error != null
          ? VistaError(error: _error!, onReintentar: _cargar)
          : d == null
          ? const Cargando()
          : _contenido(context, d),
    );
  }

  Widget _contenido(BuildContext context, Map<String, dynamic> d) {
    final tasas = (d['tasas'] as List? ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList()
      ..sort((a, b) {
        final ia = _principales.indexOf('${a['moneda']}');
        final ib = _principales.indexOf('${b['moneda']}');
        return (ia < 0 ? 999 : ia).compareTo(ib < 0 ? 999 : ib);
      });
    final porMoneda = {for (final t in tasas) '${t['moneda']}': aDouble(t['dop_por_unidad'])};
    final tasa = porMoneda[_de] ?? 0;
    final monto = Formatos.aNumero(_monto.text) ?? 0;
    final resultado = tasa == 0 ? 0 : (_haciaPesos ? monto * tasa : monto / tasa);

    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _monto,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(labelText: 'Monto en ${_haciaPesos ? _de : 'DOP'}'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 110,
                        child: DropdownButtonFormField<String>(
                          initialValue: porMoneda.containsKey(_de) ? _de : null,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Moneda'),
                          items: [for (final m in porMoneda.keys) DropdownMenuItem(value: m, child: Text(m))],
                          onChanged: (v) {
                            setState(() {
                              _de = v ?? 'USD';
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    tooltip: 'Invertir',
                    onPressed: () {
                      setState(() {
                        _haciaPesos = !_haciaPesos;
                      });
                    },
                    icon: const Icon(Icons.swap_vert),
                  ),
                  Text(
                    '${Formatos.numero(double.parse(resultado.toStringAsFixed(2)))} ${_haciaPesos ? 'DOP' : _de}',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text('1 $_de = ${Formatos.dinero(tasa)}', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
            child: Text(
              'Actualizado: ${Formatos.fechaHora(d['actualizado'] as String?)} · Fuente: ${d['fuente'] ?? '—'}\n'
              'Tasas referenciales, no oficiales del Banco Central.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Card(
            child: Column(
              children: [
                for (final t in tasas)
                  ListTile(
                    dense: true,
                    leading: CircleAvatar(child: Text('${t['moneda']}', style: const TextStyle(fontSize: 11))),
                    title: Text('${t['nombre'] ?? t['moneda']}'),
                    trailing: Text(
                      Formatos.dinero(aDouble(t['dop_por_unidad'])),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onTap: () {
                      setState(() {
                        _de = '${t['moneda']}';
                      });
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
