# Tharpon MX

La [guía de módulos cliente](docs/modulos_cliente.md) describe las pantallas conectadas a Supabase y las pruebas de integración pendientes con dos cuentas.

El [sistema visual de Flutter](docs/diseno/sistema_visual/README.md) documenta el tema oscuro, las variantes del logotipo, los componentes compartidos y las referencias de Figma.

## Estado del proyecto

La [guía de entrega 1.0.0](docs/entrega_final.md) reúne los manuales, los artefactos previstos y las comprobaciones pendientes antes de distribuir.

Cliente y Admin incorporan el sistema Dark Liquid Glass, iconos Android por flavor y navegación con confirmación de salida. Cliente incluye catálogo, guía de especies y consejos, mapa, clima, mareas, perfil, capturas y reportes. Admin gestiona el contenido y la configuración comercial de WhatsApp.

La estabilización automatizada concluyó con 66 pruebas aprobadas, análisis estático limpio y ambos APK de depuración compilados. Las seis migraciones locales coinciden con el historial alojado de Supabase. La validación física autenticada previa a publicación se detalla por módulo en el [informe de estabilización](docs/estabilizacion.md).

Consulta también la [guía geográfica](docs/modulos_geograficos.md), la [línea base en modo profile](docs/diseno/sistema_visual/medicion_profile.md), la [documentación de arranque y animaciones](docs/diseno/sistema_visual/arranque_y_movimiento.md) y el [inventario de contenido](contenido/laguna_terminos/README.md).

## Aplicaciones Android

Cliente y Admin comparten un proyecto Flutter, el tema y los componentes visuales, los servicios de autenticación y el mismo proyecto Supabase. El punto de entrada selecciona el rol exigido y la navegación se abre solo después de validar ese rol en `perfiles`.

| Flavor | Nombre | Punto de entrada | ID de Android |
| --- | --- | --- | --- |
| `cliente` | Tharpon MX | `lib/main_cliente.dart` | `com.example.tharpom_mx` |
| `admin` | Tharpon MX Admin | `lib/main_admin.dart` | `com.example.tharpom_mx.admin` |

Las dos APK se pueden instalar juntas. Android almacena los datos de cada paquete por separado. `lib/main.dart` contiene el arranque compartido y conserva Cliente como entrada por defecto.

### Configuración local de Supabase

Para ejecutar en Android por USB, guarda un archivo local `.env.android.json` en la raíz. Usa la URL del proyecto y la clave publicable `sb_publishable_…` del [panel de Supabase](https://supabase.com/dashboard/project/higowqchuedxlxlpydso/settings/api-keys). Git ignora este archivo.

```json
{
  "SUPABASE_URL": "https://higowqchuedxlxlpydso.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "CLAVE_PUBLICABLE_DEL_PROYECTO"
}
```

Desde PowerShell, ejecuta estos comandos en la raíz. Si hay varios dispositivos conectados, añade `-d` con el identificador que muestra `flutter devices`.

```powershell
flutter run --flavor cliente -t lib/main_cliente.dart --dart-define-from-file=.env.android.json
flutter run --flavor admin -t lib/main_admin.dart --dart-define-from-file=.env.android.json
```

Para generar las APK de depuración en `build/app/outputs/flutter-apk/`:

```powershell
flutter build apk --debug --flavor cliente -t lib/main_cliente.dart --dart-define-from-file=.env.android.json
flutter build apk --debug --flavor admin -t lib/main_admin.dart --dart-define-from-file=.env.android.json
```

Para colaborar, ejecuta `flutter pub get` después de clonar el repositorio y configura el archivo local con la clave publicable del proyecto. Mantén fuera de Git el archivo local y usa únicamente una clave publicable en Flutter.

### Autorización y alcance administrativo

Cliente exige un perfil activo con rol `cliente` y conserva el registro público. El registro envía el nombre como metadato y el trigger de Supabase asigna el rol `cliente`. Admin exige un perfil activo con rol `admin`. Su formulario reutiliza el diseño de acceso administrativo. RLS aplica los permisos de datos y los usuarios autenticados carecen de privilegios para actualizar `rol` o `activo`.

### Módulos de Admin

El resumen consulta conteos exactos de Supabase para perfiles, productos, promociones publicadas dentro de su vigencia y reportes pendientes. Muestra los reportes recibidos por día durante los últimos siete días si hubo actividad en al menos dos días. El menú superior izquierdo abre los módulos y el botón superior derecho abre el perfil. [Diseños móviles de Admin](https://www.figma.com/design/wAdU0cD48cLYYkIdhU04nQ?node-id=1-39)

| Módulo | Datos y operaciones |
| --- | --- |
| Productos | `productos`, `categorias_productos`, `imagenes_productos` y Storage `catalogo`. Altas, edición, publicación, borradores, eliminación y galería. |
| Categorías | `categorias_productos`. Altas, edición, orden, publicación y eliminación de categorías sin productos asociados. |
| Promociones | `promociones`. Altas, edición, precio, vigencia, producto asociado, banner, publicación y eliminación. |
| Especies | `especies`. Altas, edición, publicación, foto y eliminación. |
| Puntos de pesca | `puntos_pesca` y `puntos_especies`. Altas, edición de coordenadas, foto, publicación, eliminación y asociaciones con especies. |
| Consejos | `consejos` y `categorias_consejos`. Gestión de consejos y sus categorías, publicación, foto y eliminación. |
| Usuarios | `perfiles`. Consulta de nombre, rol, estado y fecha de registro. Los permisos actuales excluyen los cambios de rol y estado de otras cuentas. |
| Reportes | `reportes`. Consulta, filtro por estado y actualización de estado y respuesta. |
| Perfil administrativo | Perfil de la sesión validada y cierre de sesión. |

Los módulos reutilizan el tema, los estados de operación y los componentes del proyecto. `lib/modulos/admin/repositorio_admin.dart` usa la sesión autenticada de Admin para acceder a las tablas. Las escrituras y Storage se autorizan con las políticas RLS existentes. Quitar una fotografía del catálogo desvincula su registro. Los archivos existentes se conservan en el bucket porque pueden estar referenciados desde otras fichas.

El cliente conserva `RepositorioCliente`, sus modelos de producto, promoción, especie, ubicación y consejo, y sus consultas de contenido publicado. Admin usa los campos de cada tabla directamente para incluir borradores, orden, SKU y otros datos de edición. Comparte el validador de imágenes, la visualización mediante URLs firmadas y el perfil validado de la sesión.

### Confirmación por correo y recuperación

- Cliente recibe enlaces en `tharponmx://auth/callback` y Admin en `tharponmx-admin://auth/callback` en Android. Confirma ambas URL exactas con un responsable del proyecto en [Authentication → URL Configuration](https://supabase.com/dashboard/project/higowqchuedxlxlpydso/auth/url-configuration) antes de probar correos de recuperación. Cada instalación usa su propio verificador PKCE.
- El proyecto iOS conserva el callback de Cliente. Para una ejecución web, las URLs de retorno autorizadas se configuran con `SUPABASE_AUTH_REDIRECT_URL` para Cliente y `SUPABASE_ADMIN_AUTH_REDIRECT_URL` para Admin, mediante `--dart-define`.
- Para completar el intercambio PKCE, abre el enlace en la misma instalación o en el mismo navegador que solicitó el correo. Tras aceptar un enlace de recuperación, la aplicación solicita la nueva contraseña y vuelve al acceso después de guardarla.

### Recuperación y permisos después de reiniciar

El almacenamiento de Supabase guarda la sesión junto con el indicador de recuperación. La app registra el indicador antes del intercambio PKCE y lo conserva durante la renovación del token. Al reabrir, una sesión de recuperación pendiente ofrece únicamente el formulario de nueva contraseña o la opción de cancelar y cerrar sesión. Si el proceso termina antes de guardar la sesión devuelta por el servidor y el enlace ya fue consumido, solicita uno nuevo. Al instalar esta versión, las sesiones guardadas con el formato anterior se descartan una vez porque ese formato no identifica el tipo de sesión.

La app consulta `perfiles` al iniciar sesión, al restaurarla, al renovar el token y al volver a primer plano. Si la renovación coincide con la consulta de primer plano, se comparte la comprobación en curso. Las rutas quedan ocultas durante la verificación. Si se confirma el mismo rol, se conserva la navegación. Si se pierde el rol administrador, la cuenta se desactiva o falla la verificación, se descartan las rutas privadas. Una cuenta degradada y todavía activa puede volver a entrar como cliente después de cerrar sesión. RLS aplica los permisos del servidor a las operaciones de datos.

### Política de contraseñas del servidor

Supabase MCP permite revisar PostgreSQL y RLS, pero no expone la configuración alojada de Auth. El archivo `supabase/config.toml` describe el entorno local. Para aplicar la política en el proyecto alojado:

1. Abre [Authentication → Sign In / Providers → Email](https://supabase.com/dashboard/project/higowqchuedxlxlpydso/auth/providers?provider=Email) en el proyecto `higowqchuedxlxlpydso`.
2. En **Minimum password length**, establece **8**. En **Password Requirements**, selecciona la opción que exige **minúsculas, mayúsculas, números y símbolos**.
3. Guarda, vuelve a abrir la configuración y confirma ambos valores. Para las pruebas, usa una mayúscula y minúscula ASCII y un símbolo admitido por Supabase, como `!`. El formulario de Flutter también admite algunos caracteres Unicode que pueden no satisfacer las categorías del servidor.

[Política de contraseñas de Supabase](https://supabase.com/docs/guides/auth/password-security)

### Almacenamiento y enlaces de producción

- En Android e iOS, el registro de sesión y el verificador PKCE todavía usan las preferencias del SDK. Para cifrarlos en reposo, `flutter_secure_storage` puede respaldar ambas interfaces públicas de Supabase Flutter 2.x, `LocalStorage` y `GotrueAsyncStorage`. Usa Android Keystore y Keychain de iOS para la configuración nativa. Conserva sesión e indicador en un único registro, excluye los datos cifrados de copias de respaldo de Android según la configuración del plugin y prueba reinstalación, cierre de sesión y recuperación tras detener el proceso en ambas plataformas. [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage)
- Los esquemas personalizados sirven para pruebas. PKCE vincula el intercambio a la instalación que solicitó el correo. Para producción, usa URLs HTTPS verificadas en un dominio controlado por el proyecto. [Supabase y redirecciones](https://supabase.com/docs/guides/auth/redirect-urls)
- En Android, configura un **App Link** con `android:autoVerify="true"`, el host y la ruta exactos. Publica `/.well-known/assetlinks.json` con el ID de la aplicación y la huella SHA-256 del certificado que firma la versión distribuida. [Verificación de App Links](https://developer.android.com/training/app-links/verify-applinks)
- En iOS, habilita **Associated Domains** con `applinks:<dominio>` y publica `/.well-known/apple-app-site-association` con el identificador de equipo, el bundle ID y la ruta del callback. Autoriza la URL HTTPS exacta en Supabase y úsala también en el código Flutter. Verifica confirmación y recuperación con una compilación firmada antes de retirar el esquema de pruebas del destino de producción. [Associated Domains de Apple](https://developer.apple.com/documentation/xcode/supporting-associated-domains)

### Verificación

```powershell
flutter analyze
flutter test
```

Para verificar en el dispositivo, instala ambas variantes. Inicia sesión en cada una con una cuenta activa del rol correspondiente, reinicia ambas y confirma que conservan sus sesiones. Prueba el acceso con una cuenta cliente en Admin y comprueba el rechazo. Cierra sesión en una app y abre la otra para verificar que su sesión sigue activa. Para probar recuperación, abre el correo en la app que lo solicitó y reiníciala cuando aparezca el formulario. La app debe volver al formulario y mantener cerrados los módulos hasta guardar la contraseña y autenticarse de nuevo.
