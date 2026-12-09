# eFactura ITLA — App de Facturación Electrónica

Proyecto final de Desarrollo de Aplicaciones Móviles (ITLA).
**Alexander Antonio Brito Soto — Matrícula 2023-0645**

App Android hecha en **Flutter** que emite facturas electrónicas (e-CF) a la **DGII TesteCF**
usando el API del curso `https://factura.ia3x.com/apix`.

## Funciones por módulo

| Módulo | Qué hace la app |
|---|---|
| **I. Cuenta y sesión** | Registro, login, recuperar contraseña (muestra la clave temporal y obliga a cambiarla), cambiar contraseña, cerrar sesión. El token se guarda cifrado en el teléfono (Android Keystore) y un **401** devuelve al login. |
| **II. Clientes y productos** | Listas con búsqueda y paginación, crear, editar y eliminar. Al crear un cliente se consulta el **RNC en la DGII** y se llena el nombre. Productos y servicios con ITBIS 18/16/exento y unidad DGII. |
| **III. Emitir facturas** | Tipos 31, 32, 44 y 45. Cliente, productos y cantidades, totales calculados por el API **antes** de emitir, **GPS real** del teléfono, respuesta de la DGII y consulta del estado cada 3 s hasta que es final. |
| **IV. Mis facturas** | Lista paginada con filtro por tipo, detalle con items y estado, **PDF dentro de la app**, compartir por **WhatsApp**, correo o link, y **mapa** con un marcador por factura (color según el estado). |
| **V. Dashboard** | Total facturado, ITBIS, cantidad, promedio y mayor, más un gráfico de barras por día o mes, estados DGII, tipos, mejores clientes y productos más vendidos. |
| **VI. Cámara** | Foto de perfil (cámara o galería). En cada factura se pueden adjuntar fotos y una **firma dibujada** del cliente, emitir **notas de crédito (34) y débito (33)**, y **verificar facturas escaneando su QR**. |
| **VII. Contenido** | Noticias (lista y detalle), videos (miniatura y reproductor de YouTube dentro de la app), foro (ver, preguntar y responder). |
| **VIII. Calidad** | Diseño consistente con Material 3, ícono con mi cara, indicadores de carga, errores del API en español, validación de formularios y modo oscuro. |

**Extras:**
- modo oscuro
- caché offline (muestra los últimos datos sin internet)
- QR
- tasas de cambio con conversor
- borradores y proformas en PDF
- producto o servicio
- "Mi empresa" con logo
- visor de PDF
- tipos 44 y 45
- notas de débito
- firma dibujada

## Reglas del API que respeta la app

- Antes del login el header es `Authorization: <MATRÍCULA>`; después es el token, sin "Bearer".
- **El token no está en el código.** Se guarda con `flutter_secure_storage`.
- Cada factura lleva la latitud y longitud reales del teléfono (`geolocator`).
- La app no hace llamadas en bucle:
  - la búsqueda espera 400 ms;
  - el cálculo de totales espera 500 ms;
  - el estado DGII se consulta cada 3 s, con un máximo de 40 consultas.
- Con un **429** muestra el mensaje y espera los segundos que indica el servidor.
- Cada factura lleva un `uid`, así que reintentar no la duplica.

## Estructura

```
lib/
├── config/      app_config.dart (URL del API y matrícula)
├── core/        api_client.dart, api_exception.dart, session_storage.dart, cache_local.dart
├── models/      cliente, producto, factura, catalogo, contenido, pagina
├── services/    auth, cliente, producto, factura, borrador, catalogo, estadisticas, contenido, ubicacion
├── state/       session_controller.dart, tema_controller.dart (Provider)
├── screens/     auth/, clientes/, productos/, facturas/, contenido/, dashboard, perfil, QR, tasas, empresa, borradores
├── theme/       app_theme.dart (claro y oscuro)
├── utils/       validadores.dart, formatos.dart
└── widgets/     comunes.dart, lista_paginada.dart, avatar_usuario.dart, firma_pad.dart
```

## Cómo compilar

Requisitos: Flutter 3.4x, Android SDK y Java 17 o superior.

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

El APK queda en `build/app/outputs/flutter-apk/app-release.apk`.

La matrícula se puede cambiar sin tocar el código:

```powershell
flutter build apk --release --dart-define=MATRICULA=20230645
```

**Firma:** la versión release se firma con `android/app/efactura-release.jks`, usando los datos de `android/key.properties`. Ninguno de los dos archivos se sube a git; guárdelos en un lugar seguro. Sin ellos la app se compila con la llave de depuración.

## Paquetes principales

- `http`
- `provider`
- `flutter_secure_storage`
- `shared_preferences`
- `geolocator`
- `flutter_map` + `latlong2` (OpenStreetMap, sin API key)
- `fl_chart`
- `image_picker`
- `mobile_scanner`
- `pdfx`
- `share_plus`
- `url_launcher`
- `youtube_player_iframe`
- `intl`

## Guion sugerido para el video

1. Ícono en el teléfono; registro, o recuperar contraseña con su cambio obligatorio.
2. Dashboard: totales y gráfico. Modo oscuro.
3. Clientes:
   - crear uno consultando el RNC en la DGII;
   - editarlo;
   - buscarlo;
   - eliminarlo.
4. Productos: crear un producto y un servicio.
5. Nueva factura 31:
   - cliente con RNC y productos;
   - cambiar cantidades y ver los totales;
   - GPS;
   - emitir y ver la respuesta DGII hasta que quede "Aceptado".
6. Mis facturas → detalle:
   - PDF;
   - compartir por WhatsApp;
   - firma del cliente y foto adjunta.
7. Mapa de facturas.
8. Nota de crédito sobre una factura aceptada.
9. Verificar una factura con el QR del PDF.
10. Perfil: cambiar la foto con la cámara.
11. Noticias, video y foro: hacer una pregunta y responderla.
12. Extras: tasas, borradores y proforma, Mi empresa, modo sin conexión (modo avión).
