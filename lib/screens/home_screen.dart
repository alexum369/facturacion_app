import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../state/session_controller.dart';
import '../state/tema_controller.dart';
import '../widgets/avatar_usuario.dart';
import '../widgets/comunes.dart';
import 'clientes/clientes_screen.dart';
import 'contenido/foro_screen.dart';
import 'contenido/noticias_screen.dart';
import 'contenido/videos_screen.dart';
import 'dashboard_view.dart';
import 'perfil_screen.dart';
import 'verificar_qr_screen.dart';
import 'facturas/facturas_screen.dart';
import 'facturas/mapa_facturas_screen.dart';
import 'facturas/nueva_factura_screen.dart';
import 'borradores_screen.dart';
import 'empresa_screen.dart';
import 'tasas_screen.dart';
import 'productos/productos_screen.dart';

/// Opción del menú lateral.
class _OpcionMenu {
  const _OpcionMenu(this.titulo, this.icono, this.pantalla);
  final String titulo;
  final IconData icono;
  final Widget Function() pantalla;
}

/// Pantalla principal con menú lateral (Drawer). El cuerpo es el Dashboard.
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static final _dashboard = GlobalKey<DashboardViewState>();

  static final _secciones = <String, List<_OpcionMenu>>{
    'Facturación': [
      _OpcionMenu('Nueva factura', Icons.add_card, () => const NuevaFacturaScreen()),
      _OpcionMenu('Mis facturas', Icons.receipt_long, () => const FacturasScreen()),
      _OpcionMenu('Mapa de facturas', Icons.map_outlined, () => const MapaFacturasScreen()),
      _OpcionMenu('Borradores / proformas', Icons.edit_note, () => const BorradoresScreen()),
      _OpcionMenu('Verificar factura (QR)', Icons.qr_code_scanner, () => const VerificarQrScreen()),
    ],
    'Catálogos': [
      _OpcionMenu('Clientes', Icons.people_alt_outlined, () => const ClientesScreen()),
      _OpcionMenu('Productos y servicios', Icons.inventory_2_outlined, () => const ProductosScreen()),
      _OpcionMenu('Tasas de cambio', Icons.currency_exchange, () => const TasasScreen()),
    ],
    'Comunidad': [
      _OpcionMenu('Noticias', Icons.newspaper, () => const NoticiasScreen()),
      _OpcionMenu('Videos', Icons.ondemand_video, () => const VideosScreen()),
      _OpcionMenu('Foro', Icons.forum_outlined, () => const ForoScreen()),
    ],
    'Cuenta': [
      _OpcionMenu('Mi perfil', Icons.account_circle_outlined, () => const PerfilScreen()),
      _OpcionMenu('Mi empresa', Icons.storefront_outlined, () => const EmpresaScreen()),
    ],
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: () => _dashboard.currentState?.recargar(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      drawer: const _Menu(),
      body: DashboardView(key: _dashboard),
    );
  }
}

class _Menu extends StatelessWidget {
  const _Menu();

  Future<void> _cerrarSesion(BuildContext context) async {
    final ok = await confirmar(
      context,
      titulo: 'Cerrar sesión',
      mensaje: '¿Desea cerrar la sesión?',
      aceptar: 'Cerrar sesión',
    );
    if (!ok || !context.mounted) return;
    final sesion = context.read<SessionController>();
    final messenger = ScaffoldMessenger.of(context);
    final msg = await sesion.logout();
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<SessionController>().usuario;
    final tema = context.watch<TemaController>();
    final oscuro =
        tema.modo == ThemeMode.dark ||
        (tema.modo == ThemeMode.system && MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary),
            currentAccountPicture: AvatarUsuario(usuario: usuario),
            accountName: Text(usuario?.nombreCompleto ?? ''),
            accountEmail: Text('${usuario?.correo ?? ''}  ·  ${AppConfig.matricula}'),
          ),
          for (final entrada in HomeScreen._secciones.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                entrada.key.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.2),
              ),
            ),
            for (final op in entrada.value)
              ListTile(
                leading: Icon(op.icono),
                title: Text(op.titulo),
                onTap: () {
                  Navigator.pop(context); // cierra el drawer
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => op.pantalla()),
                  ).then((_) => HomeScreen._dashboard.currentState?.recargar());
                },
              ),
          ],
          const Divider(),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Modo oscuro'),
            value: oscuro,
            onChanged: (v) => tema.cambiar(v ? ThemeMode.dark : ThemeMode.light),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Cerrar sesión'),
            onTap: () => _cerrarSesion(context),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
