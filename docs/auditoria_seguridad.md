# Auditoría de seguridad previa a publicación

La implementación local posterior y su validación se documentan en [Correcciones de seguridad](correcciones_seguridad.md). Los hallazgos de esta auditoría describen la línea base.

**Alcance.** Tharpon MX Cliente y Admin, rama `feature/redisenio-visual`, base `02ed75e`, 2 de diciembre de 2026. Revisión estática del código y del historial Git alcanzable, contraste en solo lectura con los catálogos de Supabase alojado y consulta de avisos públicos. Las conclusiones confirmadas por configuración se distinguen de las comprobaciones que requieren un entorno de prueba y cuentas separadas. Las 66 pruebas de estabilización son evidencia previa y no representan una prueba de autorización contra la API alojada.

## Hallazgos confirmados

| Prioridad | Severidad | Evidencia e impacto | Corrección propuesta y criterio de aceptación |
| --- | --- | --- | --- |
| P0 | Alta | **Storage permite leer objetos fuera del catálogo publicado.** `catalogo_lectura` en `storage.objects` concede SELECT a perfiles activos para todo `catalogo`, con independencia de referencias, visibilidad o vigencia. El inventario alojado contiene 13 objetos, 12 con al menos una referencia publicada y 1 sin referencia visible. El conteo no determina si ese objeto es un borrador, un huérfano o un marcador de carpeta, ni acredita una descarga. La RLS de las fichas no protege por sí sola los objetos. | Adoptar y verificar en staging la [propuesta existente](propuesta_storage_catalogo.md). Restringir lectura a referencias elegibles por tipo, publicación, categoría y vigencia. Conservar las operaciones de Admin. Probar lectura y firma autorizadas para una ficha publicada, rechazo para borradores, caducadas y huérfanas, y continuidad de las 12 referencias vigentes. Medir el coste de la política antes de autorizar la migración alojada. |
| P0 | Alta para distribución | **Firma de depuración en release.** `android/app/build.gradle.kts` asigna `signingConfigs.getByName("debug")` a release para ambos flavors. El riesgo afecta la integridad de la distribución y la continuidad de actualizaciones. | Configurar firma de distribución protegida y verificar certificado, IDs de paquete, instalación y actualización en ambos artefactos. Conservar claves fuera de Git y de Flutter. |
| P1 | Media | **Sesiones y PKCE en preferencias.** `lib/main.dart` y `lib/compartido/servicios/almacen_sesion.dart` usan preferencias en la persistencia. Los sabores separan claves de sesión y PKCE, pero no se configura cifrado específico para esos registros. El manifiesto principal no declara exclusiones de copia de seguridad para sesiones. La recuperación de la sesión desde una copia depende de Android, fabricante y reglas efectivas del APK. | Usar almacenamiento respaldado por Android Keystore y excluir sesiones y verificadores del respaldo y de la transferencia de dispositivo. Probar actualización desde el almacenamiento anterior, recuperación interrumpida, restauración y cierre independiente de ambos flavors. |
| P1 | Media | **Vigencia de firmas después de cambios de acceso.** `RepositorioCliente.firmar` solicita 300 segundos y reutiliza las firmas aproximadamente cuatro minutos. Una URL ya emitida conserva capacidad de acceso en origen hasta su vencimiento, independientemente de cerrar sesión; cachés pueden afectar el resultado observado. No se obtuvo ni se mostró ninguna firma alojada. | Documentar la ventana esperada; probar caducidad con recurso sintético y cliente sin caché en staging, tras despublicar y tras cerrar sesión. Evaluar TTL y caché con el flujo normal de fotografías. Una revocación global requiere una decisión aparte por su impacto en enlaces existentes. |
| P2 | Baja | **Perfil propio de una cuenta inactiva aún legible.** `perfil_lectura` exige ID propio o Admin, pero la rama de ID propio no comprueba actividad. El permiso de edición sí la exige. El cliente usa el perfil para verificar el estado. | Decidir si esta lectura es intencional. Si se endurece, preservar la validación de perfiles inactivos y sus mensajes; probar que no se abra navegación privada. |
| P2 | Baja | **Configuración comercial editable y eliminable por Admin vía API.** La política Admin es ALL y el grant de tabla incluye DELETE. La pantalla utiliza guardado y publicación, sin operación de eliminación. No se observó permiso de escritura para Cliente por RLS. | Confirmar si se necesita borrar la fila comercial. Si se desea limitar el alcance, conservar INSERT/UPDATE para configuración inicial y edición, y verificar rechazo de DELETE para Admin. |

**Crítico.** Ningún hallazgo crítico confirmado dentro del alcance observado. **Informativo.** Los dos buckets son privados y limitan archivos a 5 MiB y MIME JPEG, PNG o WebP.

## Matriz de autorización de base de datos

Las 17 tablas públicas tienen RLS activa. Los grants de tabla no mostraron acceso para `anon` o `PUBLIC`. Se revisaron además los grants de columna sensibles de perfiles y reportes. Cliente y Admin comparten el rol PostgreSQL `authenticated`; el perfil activo, la propiedad y RLS determinan las capacidades. Las seis versiones instaladas coinciden con los archivos locales hasta `20261202053221`. La compatibilidad del estado alojado se contrastó por metadatos y políticas; el replay completo en una base vacía queda pendiente.

| Tablas | Cliente activo | Admin activo | Inactivo |
| --- | --- | --- | --- |
| `perfiles` | Lee su perfil; actualiza solo nombre y avatar propios | Lee perfiles; actualiza solo nombre y avatar propios | Lee solo su perfil; sin escritura |
| `categorias_productos`, `productos`, `imagenes_productos`, `promociones` | Lectura de contenido elegible según publicación, padres visibles y vigencia | CRUD | Sin acceso |
| `especies`, `puntos_pesca`, `categorias_consejos`, `consejos`, `puntos_especies` | Lectura de contenido publicado y asociaciones con ambos lados visibles | CRUD | Sin acceso |
| `especies_consejos`, `especies_categorias_equipo` | Lectura de relaciones con ambos lados publicados | Lectura, alta y baja de vínculos | Sin acceso |
| `capturas`, `notas`, `favoritos_consejos` | CRUD propio; favoritos nuevos o editados requieren consejo visible | Mismo límite por propietario | Sin acceso |
| `reportes` | Lee los propios; crea con propietario propio, título y descripción | Lee todos; actualiza solo estado y respuesta; puede crear propios | Sin acceso |
| `configuracion` | Lee configuración publicada | CRUD | Sin acceso |

Los grants de `perfiles` excluyen cambios de rol y actividad. El registro asigna el rol Cliente mediante trigger. Las funciones de autorización `privado.activo` y `privado.es_admin` consultan el perfil y tienen `search_path` vacío y ejecución denegada a `anon`. El cierre de sesión de Flutter tiene alcance local; el diseño separa las dos instalaciones. La política `personal_propio` exige cuenta activa y que el primer segmento de la ruta coincida con el ID de la sesión, tanto para lectura como para escritura. Admin no tiene una excepción general para fotografías personales de terceros. La subida, sustitución y eliminación de objetos de `catalogo` requieren Admin activo según la política observada. La UI desvincula fotografías de catálogo y conserva objetos previos; la corrección P0 también debe cubrir esos archivos sin referencia.

## Riesgos pendientes de verificación

| Severidad potencial | Riesgo y evidencia | Validación defensiva pendiente |
| --- | --- | --- |
| Alta | Diferencias entre la matriz RLS y el comportamiento de Storage o PostgREST con sesiones reales. La revisión de metadatos no certifica toda la API. | En staging, con objetos sintéticos y cuentas separadas, comprobar CRUD y firma para anónimo, dos clientes, Admin activo e inactivo. Confirmar también que un usuario no pueda modificar datos ajenos ni cambiar su rol. Revisar inventario de credenciales S3 y proxies con el responsable del proyecto. |
| Media | Auth alojado y expiración de sesión. El TOML es local. La política de contraseñas, confirmación de correo, límites, MFA de Admin y TTL alojado requieren revisión en el panel. | Comprobar ajustes alojados y flujos de registro, PKCE, enlaces vencidos, renovación, cierre local y retirada de rol o actividad sin imprimir tokens. Revisar MFA para Admin y sus implicaciones operativas. |
| Media | Android usa esquemas personalizados y una actividad exportada. `main.dart` limita el callback al esquema, host y ruta esperados y rechaza tokens en la URL. El sistema operativo no verifica la propiedad del esquema. | Validar resolución de enlaces en Android y migrar a App Links HTTPS verificados antes de distribución. Revisar manifiestos fusionados de release, política de tráfico, módulos exportados y permisos efectivos. |
| Media | Posible exposición en logs de SDK, errores o herramientas de compilación. El código leído no mostró llamadas directas a `print` o `debugPrint` para credenciales. | Revisar registros redacted de APK release al iniciar sesión, recuperar contraseña, firmar imágenes y fallar una consulta. Excluir URL firmadas, identificadores privados, encabezados y cuerpos sensibles. |
| Media | Cobertura parcial de dependencias Android y Flutter. | Escanear lockfile, dependencias transitivas de Gradle y versión del SDK con fuentes oficiales; confirmar rangos aplicables y conservar la evidencia del candidato de distribución. |

## Historial, configuración y avisos públicos

El análisis por patrones de secretos recorrió los 38 commits alcanzables de referencias locales con salida limitada a nombres de archivos. No reportó coincidencias de claves privadas, JWT completos, claves secretas de Supabase, PAT de GitHub o credenciales incluidas en URLs. El archivo `.env.android.json` está ignorado. La entrada Flutter exige una clave publicable y HTTPS. La auditoría por patrones no sustituye un escáner especializado ni cubre ramas remotas no presentes, artefactos históricos comprimidos, secretos externos o el binario final. Antes de distribuir, revisar también ambos APK y posibles archivos históricos con salida censurada.

El lockfile fija `supabase_flutter 2.18.3`, `gotrue 2.27.3`, `storage_client 2.8.1`, `http 1.6.0` e `image_picker_android 0.8.13+25`. El aviso del selector Android identifica como primera corrección la versión 0.8.12+18; la versión fijada es posterior. El aviso de inyección de cabeceras de `http` afecta versiones anteriores a 0.13.3; la fijada es posterior. Esto es un contraste puntual, con el inventario transitivo de Android y los avisos del SDK todavía pendientes. [Avisos de Flutter](https://github.com/flutter/packages/security/advisories) · [CVE del selector](https://osv.dev/vulnerability/CVE-2024-54462) · [Avisos de Pub](https://osv.dev/list?ecosystem=Pub)

## Orden antes de generar los APK de lanzamiento

1. Validar y aprobar el ajuste de Storage en staging y configurar la firma definitiva de ambos flavors.
2. Proteger la persistencia de sesión y verificar respaldo, recuperación y expiración en dispositivos.
3. Ejecutar la matriz integral de base de datos y Storage, verificar enlaces y registros y cerrar la revisión de dependencias.
4. Repetir análisis, pruebas automatizadas, replay de migraciones en una base de prueba y verificación de artefactos firmados. Registrar quién autoriza cada despliegue.

Referencias del proveedor sobre la [autorización de Storage](https://supabase.com/docs/guides/storage/security/access-control), [firmas y revocación](https://supabase.com/docs/guides/storage/security/signing-keys), [Auto Backup de Android](https://developer.android.com/identity/data/autobackup) y [firma de aplicaciones](https://developer.android.com/studio/publish/app-signing).
