// Pruebas de humo: cada pantalla se dibuja en tamaño de teléfono sin
// errores de diseño (overflow) ni excepciones. En flutter_test toda llamada
// HTTP devuelve 400, así que también se prueba el manejo de errores del API.
// Alexander Antonio Brito Soto - Matrícula 2023-0645
import 'package:facturacion_app/models/factura.dart';
import 'package:facturacion_app/screens/auth/login_screen.dart';
import 'package:facturacion_app/screens/auth/recuperar_clave_screen.dart';
import 'package:facturacion_app/screens/auth/registro_screen.dart';
import 'package:facturacion_app/screens/clientes/cliente_form_screen.dart';
import 'package:facturacion_app/screens/facturas/estado_emision_screen.dart';
import 'package:facturacion_app/screens/facturas/nota_screen.dart';
import 'package:facturacion_app/screens/facturas/nueva_factura_screen.dart';
import 'package:facturacion_app/screens/productos/producto_form_screen.dart';
import 'package:facturacion_app/screens/tasas_screen.dart';
import 'package:facturacion_app/state/session_controller.dart';
import 'package:facturacion_app/theme/app_theme.dart';
import 'package:facturacion_app/widgets/firma_pad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _factura = Factura.fromJson({
  'id': 'f1',
  'ncf': 'E310000000001',
  'tipo_ecf': '31',
  'receptor': {'rnc': '131880681', 'razon_social': 'EMPRESA EJEMPLO SRL'},
  'subtotal': 2000,
  'total_itbis': 360,
  'total': 2360,
  'estado_dgii': 'aceptado',
  'mensaje_dgii': 'Aceptado por la DGII',
  'track_id': 'abc-123',
});

Future<void> _mostrar(WidgetTester tester, Widget pantalla, {bool oscuro = false}) async {
  // Moto g77 aprox.: 393 x 851 dp.
  tester.view.physicalSize = const Size(393 * 2.75, 851 * 2.75);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => SessionController(),
      child: MaterialApp(theme: oscuro ? AppTheme.oscuro() : AppTheme.claro(), home: pantalla),
    ),
  );
  // Deja terminar las llamadas (fallidas) al API y los temporizadores.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 600));
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
    await initializeDateFormatting('es_DO');
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final pantallas = <String, Widget Function()>{
    'Login': () => const LoginScreen(),
    'Registro': () => const RegistroScreen(),
    'Recuperar clave': () => const RecuperarClaveScreen(),
    'Nuevo cliente': () => const ClienteFormScreen(),
    'Nuevo producto': () => const ProductoFormScreen(),
    'Nueva factura': () => NuevaFacturaScreen(
      tipoInicial: '32',
      lineasIniciales: [
        LineaNueva(descripcion: 'Servicio de desarrollo móvil con nombre largo', precio: 1500, cantidad: 2),
      ],
    ),
    'Estado DGII': () => EstadoEmisionScreen(factura: _factura),
    'Nota de crédito': () => NotaScreen(factura: _factura, credito: true),
    'Nota de débito': () => NotaScreen(factura: _factura, credito: false),
    'Firma': () => const FirmaScreen(),
    'Tasas (error del API)': () => const TasasScreen(),
  };

  for (final e in pantallas.entries) {
    for (final oscuro in [false, true]) {
      testWidgets('${e.key} se dibuja sin errores${oscuro ? ' (oscuro)' : ''}', (tester) async {
        await _mostrar(tester, e.value(), oscuro: oscuro);
        expect(tester.takeException(), isNull);
        expect(find.byType(Scaffold), findsWidgets);
      });
    }
  }

  testWidgets('Login valida campos vacíos', (tester) async {
    await _mostrar(tester, const LoginScreen());
    await tester.tap(find.byType(FilledButton).first);
    await tester.pump();
    expect(find.textContaining('obligatori'), findsWidgets);
  });

  testWidgets('Nueva factura 31 sin cliente no deja emitir', (tester) async {
    await _mostrar(
      tester,
      NuevaFacturaScreen(
        tipoInicial: '31',
        lineasIniciales: [LineaNueva(descripcion: 'X', precio: 100)],
      ),
    );
    // Baja hasta el final del formulario, donde está el aviso junto al botón Emitir.
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
      await tester.pump();
    }
    expect(find.textContaining('requiere un cliente con RNC'), findsWidgets);
  });
}
