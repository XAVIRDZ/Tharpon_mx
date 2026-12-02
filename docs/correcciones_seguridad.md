# Correcciones de seguridad

## Storage

La migración local `20261202062259_restringir_lectura_catalogo.sql` aplica la [propuesta auditada](propuesta_storage_catalogo.md). Evalúa referencias exactas de productos, promociones vigentes, especies, consejos y lugares. Las rutas sin referencia visible quedan excluidas para Cliente. Se conservan la política administrativa y la de fotografías personales.

La reversión está en `supabase/rollback/restringir_lectura_catalogo.sql`. Restaura la lectura amplia anterior, por lo que solo debe usarse con autorización y tras evaluar la exposición. No se aplicó en producción. No hay Docker ni PostgreSQL local disponibles en este entorno. Queda pendiente aplicar las migraciones en una instancia aislada y verificar publicación, vigencia, archivos huérfanos y operaciones con Admin, Cliente, inactivo y anónimo.

## Android

`android/app/build.gradle.kts` configura firmas independientes. Establece en un entorno local protegido las variables `THARPON_CLIENTE_KEYSTORE`, `THARPON_CLIENTE_STORE_PASSWORD`, `THARPON_CLIENTE_KEY_ALIAS` y `THARPON_CLIENTE_KEY_PASSWORD`. Para Admin usa el prefijo `THARPON_ADMIN_`. La compilación release exige los cuatro valores y un archivo existente para su flavor.

Para una primera distribución, genera un almacén distinto por flavor con `keytool -genkeypair -keyalg RSA -keysize 3072 -validity 10000 -keystore RUTA_LOCAL -alias ALIAS`, con contraseña introducida en el diálogo de la herramienta. Si ya se distribuyó una versión, confirma primero el certificado y la clave de actualización registrados. Guarda los almacenes fuera del repositorio, conserva un respaldo cifrado separado y almacena las contraseñas en un gestor. Evita introducir contraseñas como argumentos o guardarlas en el historial. Verifica la huella y los identificadores de ambos paquetes antes de distribuir.

Después de configurar las credenciales definitivas, desde PowerShell:

```powershell
foreach ($flavor in 'cliente','admin') {
  flutter build apk --release --flavor $flavor -t "lib/main_$flavor.dart" --dart-define-from-file=.env.android.json
  flutter build appbundle --release --flavor $flavor -t "lib/main_$flavor.dart" --dart-define-from-file=.env.android.json
}
```

## Sesiones y fotografías

Android usa `flutter_secure_storage 11.2.0` para sesión y PKCE. La migración verifica la copia antes de retirar la preferencia anterior. Las claves seguras se separan por flavor y host. El formato histórico que carece de marca de recuperación sigue el criterio de descarte previo. El manifiesto excluye preferencias del respaldo y de la transferencia. El plugin requiere Android 7 (API 24) como mínimo.

Las fotos personales se desalojan de la caché de imágenes Flutter al desmontar la vista o cambiar de cuenta, ruta o firma. Se mantienen la renovación y la caché de firmas por repositorio. Se evaluó acortar los 300 segundos y se conserva el valor mientras se comprueba el coste de renovación en el teléfono. Una URL ya emitida puede seguir vigente hasta caducar y una caché externa o una copia descargada puede sobrevivir al cierre de sesión.

## Evidencia de validación

- `flutter analyze --no-pub` sin incidencias y 67 pruebas aprobadas. La prueba nueva usa almacenamiento simulado para verificar migración de sesión y PKCE, separación de espacios y eliminación.
- Compilaron ambos APK debug ARM64 sin credenciales de backend. Gradle rechazó `preClienteReleaseBuild` y `preAdminReleaseBuild` con el mensaje esperado de firma faltante. No se generaron artefactos release.
- Se inspeccionaron las entradas descomprimidas de los dos APK debug con patrones de JWT y claves secretas; se distinguió el marcador PEM incluido en el kernel de un bloque de clave real. No se detectaron bloques PEM completos. Este control por patrones no sustituye la revisión del candidato release.
- Archivos principales: `lib/main.dart`, `lib/compartido/servicios/almacen_seguro.dart`, `lib/compartido/widgets/contenido_cliente.dart`, manifiesto y reglas de respaldo Android, configuración Gradle, dependencia y lockfile, migración, reversión y `test/almacen_seguro_test.dart`.

## Pendientes antes de distribuir

- Validar Storage y su reversión con cuentas sintéticas en staging. Solicitar autorización antes de producción.
- Comprobar en Android el arranque sobre una instalación anterior, migración de recuperación, aislamiento entre sabores, cierre de sesión, respaldos y recarga de fotos.
- Configurar las firmas definitivas, inspeccionar los APK y AAB de lanzamiento, verificar los logs censurados y completar la revisión de avisos para dependencias transitivas de Gradle y el SDK.
- Repetir el recorrido autenticado de Cliente y Admin según el [informe de estabilización](estabilizacion.md).
