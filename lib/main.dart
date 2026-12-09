import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'state/session_controller.dart';
import 'state/tema_controller.dart';

/// Punto de entrada.
/// Proyecto Final - Desarrollo de Aplicaciones Móviles (ITLA)
/// Alexander Antonio Brito Soto - Matrícula 2023-0645
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  await initializeDateFormatting('es_DO');

  final tema = TemaController();
  await tema.cargar();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SessionController()..iniciar()),
        ChangeNotifierProvider.value(value: tema),
      ],
      child: const FacturacionApp(),
    ),
  );
}
