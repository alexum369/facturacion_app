// Pruebas unitarias de modelos, validadores y formatos (sin red).
// Alexander Antonio Brito Soto - Matrícula 2023-0645
import 'package:facturacion_app/models/cliente.dart';
import 'package:facturacion_app/models/factura.dart';
import 'package:facturacion_app/models/pagina.dart';
import 'package:facturacion_app/models/producto.dart';
import 'package:facturacion_app/utils/formatos.dart';
import 'package:facturacion_app/utils/validadores.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
    await initializeDateFormatting('es_DO');
  });

  group('Validadores', () {
    test('RNC acepta 9 u 11 dígitos y vacío', () {
      expect(Validadores.rnc('131880681'), isNull);
      expect(Validadores.rnc('001-1234567-8'), isNull);
      expect(Validadores.rnc(''), isNull);
      expect(Validadores.rnc('', obligatorio: true), isNotNull);
      expect(Validadores.rnc('12345'), isNotNull);
      expect(Validadores.rnc('13188068A'), isNotNull);
    });

    test('correo y clave', () {
      expect(Validadores.correo('a@b.com'), isNull);
      expect(Validadores.correo('malo'), isNotNull);
      expect(Validadores.correoOpcional(''), isNull);
      expect(Validadores.clave('12345'), isNotNull);
      expect(Validadores.clave('123456'), isNull);
    });

    test('números', () {
      expect(Validadores.numeroPositivo('0'), isNotNull);
      expect(Validadores.numeroPositivo('1,500.50'), isNull);
      expect(Validadores.numeroNoNegativo('-1'), isNotNull);
      expect(Validadores.telefono('809-555-1234'), isNull);
      expect(Validadores.telefono('5551234'), isNotNull);
    });
  });

  group('Modelos', () {
    test('Producto lee números como texto o número', () {
      final p = Producto.fromJson({
        'id': 7,
        'nombre': 'Mouse',
        'precio': '850.5',
        'tasa_itbis': 16,
        'bien_servicio': 2,
      });
      expect(p.id, '7');
      expect(p.precio, 850.5);
      expect(p.esServicio, isTrue);
      expect(p.precioConItbis, closeTo(986.58, 0.01));
    });

    test('Cliente sin RNC', () {
      final c = Cliente.fromJson({'id': 'x', 'nombre': 'Juan'});
      expect(c.tieneRnc, isFalse);
      expect(c.toJson()['rnc'], '');
    });

    test('Factura con receptor, ubicación e items', () {
      final f = Factura.fromJson({
        'id': 'f1',
        'ncf': 'E310000000001',
        'tipo_ecf': '31',
        'receptor': {'rnc': '131880681', 'razon_social': 'EMPRESA SRL'},
        'total': 2360,
        'estado_dgii': 'aceptado',
        'ubicacion': {'latitud': 18.48, 'longitud': -69.93},
        'items': [
          {'linea': 1, 'descripcion': 'Servicio', 'cantidad': 2, 'precio_unitario': 1000, 'tasa_itbis': 18},
        ],
      });
      expect(f.receptorTexto, 'EMPRESA SRL');
      expect(f.tieneUbicacion, isTrue);
      expect(f.items.single.cantidad, 2);
      expect(f.admiteNotas, isTrue);
      expect(EstadoDgii.esFinal(f.estado), isTrue);
      expect(EstadoDgii.esFinal('enviado'), isFalse);
    });

    test('Factura sin receptor es consumidor final', () {
      final f = Factura.fromJson({'id': 1, 'ncf': 'E32', 'tipo_ecf': '32'});
      expect(f.receptorTexto, 'Consumidor final');
      expect(f.tieneUbicacion, isFalse);
    });

    test('LineaNueva calcula importe e ITBIS y respeta el tipo 44', () {
      final l = LineaNueva(descripcion: 'X', precio: 100, cantidad: 3, descuento: 50, tasaItbis: 18);
      expect(l.importe, 250);
      expect(l.itbis, 45);
      expect(l.toJson()['tasa_itbis'], 18);
      expect(l.toJson(exento: true)['tasa_itbis'], 0);
    });

    test('Pagina lee total y lista', () {
      final p = Pagina.desdeJson(
        {
          'total': 42,
          'pagina': 2,
          'clientes': [
            {'id': 'a', 'nombre': 'A'},
          ],
        },
        'clientes',
        Cliente.fromJson,
      );
      expect(p.total, 42);
      expect(p.pagina, 2);
      expect(p.items.single.nombre, 'A');
    });

    test('Calculo con avisos', () {
      final c = Calculo.fromJson({
        'subtotal': 100,
        'total_itbis': 18,
        'total': 118,
        'valida_para_emitir': false,
        'avisos': ['Falta RNC'],
      });
      expect(c.total, 118);
      expect(c.validaParaEmitir, isFalse);
      expect(c.avisos, ['Falta RNC']);
    });
  });

  group('Formatos', () {
    test('dinero y número', () {
      expect(Formatos.dinero(1234.5), 'RD\$ 1,234.50');
      expect(Formatos.aNumero('1,500.25'), 1500.25);
      expect(Formatos.aNumero('abc'), isNull);
    });

    test('fecha', () {
      expect(Formatos.fecha('2026-11-23'), '23/11/2026');
    });
  });
}
