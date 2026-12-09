import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'core/cache_local.dart';
import 'screens/auth/cambiar_clave_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_screen.dart';
import 'state/session_controller.dart';
import 'state/tema_controller.dart';
import 'theme/app_theme.dart';
import 'widgets/comunes.dart';

/// Raíz de la app: tema, idioma y la pantalla inicial según la sesión.
class FacturacionApp extends StatelessWidget {
  const FacturacionApp({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SessionController>();
    final tema = context.watch<TemaController>();

    return MaterialApp(
      title: AppConfig.nombreApp,
      debugShowCheckedModeBanner: false,
      navigatorKey: sesion.navigatorKey,
      scaffoldMessengerKey: sesion.messengerKey,
      theme: AppTheme.claro(),
      darkTheme: AppTheme.oscuro(),
      themeMode: tema.modo,
      locale: const Locale('es', 'DO'),
      supportedLocales: const [Locale('es', 'DO'), Locale('es'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Aviso global cuando se muestran datos guardados (sin conexión).
      builder: (context, child) => Column(
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: CacheLocal.instance.sinConexion,
            builder: (context, offline, _) => !offline
                ? const SizedBox.shrink()
                : Material(
                    color: Colors.orange.shade800,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                        child: Row(
                          children: const [
                            Icon(Icons.cloud_off, color: Colors.white, size: 16),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Sin conexión: mostrando datos guardados',
                                style: TextStyle(color: Colors.white, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
          Expanded(
            child: ValueListenableBuilder<bool>(
              valueListenable: CacheLocal.instance.sinConexion,
              // Si el aviso ocupa la barra de estado, la app no debe dejar ese espacio otra vez.
              builder: (context, offline, _) =>
                  offline ? MediaQuery.removePadding(context: context, removeTop: true, child: child!) : child!,
            ),
          ),
        ],
      ),
      // La raíz cambia sola cuando cambia el estado de la sesión.
      home: switch (sesion.estado) {
        EstadoSesion.cargando => const Scaffold(body: Cargando()),
        EstadoSesion.sinSesion => const LoginScreen(),
        EstadoSesion.conSesion when sesion.debeCambiarClave => const CambiarClaveScreen(obligatorio: true),
        EstadoSesion.conSesion => const HomeScreen(),
      },
    );
  }
}
