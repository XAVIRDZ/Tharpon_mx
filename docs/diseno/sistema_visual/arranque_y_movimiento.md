# Arranque y movimiento de Tharpon MX

## Identidad Android

Los dos flavors usan `@mipmap/ic_launcher` con recursos independientes en `android/app/src/cliente/res` y `android/app/src/admin/res`. Ambos iconos toman la silueta de `assets/logos/logo_tarpon.png`. Cliente combina grafito y plata. Admin combina grafito y dorado tenue.

Cada flavor incluye cinco densidades para lanzadores clásicos y un icono adaptativo con fondo, primer plano y capa monocromática. Android aplica la máscara del lanzador. El fondo nativo oscuro y el logotipo blanco completo se comparten en `android/app/src/main/res`. Android 12 y posteriores usan los atributos de la pantalla de inicio del sistema. Las versiones anteriores usan `launch_background.xml`. Los identificadores de los paquetes y los esquemas de enlaces se conservan.

## Componentes de Flutter

| Componente | Uso |
| --- | --- |
| `PulsoCristal` | Pinta ondas expansivas, anillo, corrientes de marea, skeleton y avance indeterminado. |
| `SabaloNadando` | Desplaza y gira el símbolo del logo original con la misma fase que las ondas del arranque. |
| `SkeletonCristal` | Presenta formas de tarjetas o de lista durante consultas sin resultados disponibles todavía. |
| `ProgresoImagenCristal` | Indica la transferencia en curso y muestra 100 % cuando Storage confirma la recepción. Después indica el guardado del registro. La versión del SDK en uso no expone bytes transferidos. |
| `EstadoOperacion`, `PanelEstadoApp` | Integran aparición de estados, confirmación visual, errores y acciones de reintento existentes. |
| `TransicionEstado`, `EntradaModulo` | Aplican fundido y desplazamiento breve. Cliente conserva las pantallas visitadas y silencia los tickers de sus módulos ocultos. |

`CustomPainter` recibe la animación como señal de repintado y está aislado con `RepaintBoundary`. Las animaciones repetitivas observan el ciclo de vida y `TickerMode`; con movimiento reducido muestran un cuadro estático. La bienvenida está vinculada al resultado de la inicialización real.

## Archivos modificados

- **Android** · `android/app/build.gradle.kts` y recursos de iconos y arranque bajo `android/app/src/{main,cliente,admin}/res`.
- **Arranque y navegación** · `lib/main.dart`, `lib/modulos/inicio/pantalla_bienvenida.dart`, `lib/modulos/navegacion/pantalla_navegacion.dart`, `lib/modulos/admin/pantalla_admin.dart` y `lib/modulos/equipamiento/pantalla_equipamiento.dart`.
- **Animaciones y estados** · `lib/compartido/widgets/{movimiento_cristal,estado_operacion,contenido_cliente}.dart`, `lib/modulos/mareas/pantalla_mareas.dart` y `lib/modulos/admin/{configuracion_tienda,pantalla_gestion_admin}.dart`.
- **Recepción de fotografías** · `lib/compartido/servicios/repositorio_cliente.dart`, `lib/modulos/admin/{repositorio_admin,editor_admin,vinculos_admin}.dart`, `lib/modulos/capturas/pantalla_capturas.dart` y `lib/modulos/perfil/pantalla_perfil.dart`.

## Comandos

```powershell
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub --target-platform android-arm64 --flavor cliente -t lib/main_cliente.dart --dart-define-from-file=.env.android.json
flutter build apk --debug --no-pub --target-platform android-arm64 --flavor admin -t lib/main_admin.dart --dart-define-from-file=.env.android.json
```
