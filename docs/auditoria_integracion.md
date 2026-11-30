# Auditoría de integración de Tharpon MX

## Evidencia

- Las pruebas automatizadas de `test/integracion_flavors_test.dart` ejecutan los repositorios Flutter con HTTP simulado y un conjunto de datos común. Cubren la publicación, las relaciones, las promociones vencidas, la respuesta de un reporte, la consulta del perfil, la firma de objetos y la recarga de pantalla. El simulador comprueba la forma de las solicitudes. RLS se verifica por separado.
- En Supabase alojado, las consultas de solo lectura revisaron RLS, las expresiones de las políticas, los privilegios de columnas de `perfiles`, la función de autorización de Admin y la configuración de los buckets. La verificación de escritura con las sesiones reales queda reservada para la prueba autorizada.
- Los buckets `catalogo` y `personal` son privados, con JPG, PNG y WebP de hasta 5 MB. `personal` aísla carpetas por usuario. La política actual de `catalogo` permite la lectura a cuentas activas aunque el registro que refiere al archivo sea un borrador. Las fichas y sus asociaciones sí conservan las reglas de visibilidad de sus tablas. Para exigir privacidad de fotos de borradores, hace falta aprobar un cambio de política que autorice las rutas referenciadas por fichas publicadas y sus relaciones vigentes. Antes de aplicarlo deben inventariarse las rutas vinculadas y probarse los formatos de ruta existentes. Las URLs ya firmadas caducan por separado.

## Sincronización

Cliente vuelve a consultar al entrar de nuevo en Equipo, Especies, Consejos y Mapa. Un gesto de actualización vuelve a consultar cada lista, incluido el catálogo y el carrusel en Equipo, la lista de promociones, el mapa fuera de su área interactiva, el perfil y los reportes. El mapa y el contador de puntos de Inicio comparten el resultado. Las consultas de Admin mantienen su actualización manual. Las promociones también se filtran por vigencia al consultarse y cuando vence una oferta mostrada.

Para este flujo, recargar al abrir y mediante gesto es suficiente. Reportes sería el primer candidato a Realtime si se necesitara que una respuesta aparezca mientras el usuario mantiene esa pantalla abierta. En ese caso, la suscripción tendría alcance de usuario y de pantalla y se liberaría al salir o cerrar sesión. Una señal de cambio sería suficiente para volver a consultar bajo RLS. [Supabase Realtime y autorización](https://supabase.com/docs/guides/realtime/subscribing-to-database-changes)

## Prueba física con datos temporales

### Resultado de recuperación en Android

El 30 de noviembre de 2026 se confirmó que la recuperación de Admin funciona en el dispositivo físico tras configurar las redirecciones del proyecto alojado. Antes del ajuste, el correo de Admin terminaba en `localhost`. Cliente redirigió a su aplicación. Esa observación de Cliente confirma el destino del enlace, mientras que la confirmación de Admin cubre la recuperación completa.

Los destinos son `tharponmx://auth/callback` para Cliente y `tharponmx-admin://auth/callback` para Admin. Android asigna cada destino a su paquete correspondiente. Si el fallo reaparece, comprueba la URL exacta en [Authentication → URL Configuration](https://supabase.com/dashboard/project/higowqchuedxlxlpydso/auth/url-configuration) y solicita un correo nuevo en el mismo dispositivo. Si la URL ya figura en la lista, revisa la plantilla «Reset Password». [Documentación de redirecciones](https://supabase.com/docs/guides/auth/redirect-urls)

### Ejecución autorizada del lote

El lote `QA-INTEGRACION-20261130-FINAL` se ejecutó con sesiones reales en Android. Admin creó y editó la categoría y el producto, publicó el producto y actualizó su precio a MXN 18.75 y las existencias a 7. Cliente vio el producto al recargar y mostró la promoción vigente, omitiendo la vencida. Supabase confirmó la edición de la especie, el vínculo con el punto y la publicación del consejo. Admin cargó y reemplazó la fotografía del producto. El endpoint público de una imagen temporal respondió HTTP 400 sin sesión.

Cliente A vio la respuesta de su reporte después de que Admin lo marcó como resuelto. Cliente B no vio el reporte de A y el cambio de cuenta en Cliente conservó la sesión de Admin. La limpieza SQL retiró las nueve filas temporales registradas, su vínculo y sus referencias de imagen. El inventario histórico con UUID y rutas exactas está en `build/qa-integracion-final/inventario.json`, fuera del seguimiento de Git.

En la revisión de cierre, `flutter analyze` terminó sin incidencias y `flutter test` aprobó las 49 pruebas. Las consultas al proyecto alojado se limitaron a verificar la limpieza y el estado de las políticas actuales. La [propuesta de Storage y su reversión](propuesta_storage_catalogo.md) quedan para revisión.

La limpieza del lote quedó verificada. Supabase confirmó cero filas por prefijo y UUID, cero vínculos y cero referencias de imagen. Tras el borrado manual de la carpeta temporal, una consulta de solo lectura por prefijo de ruta y por los cuatro UUID inventariados confirmó **cero objetos del lote en `catalogo`**, incluidos los tres PNG y el marcador de carpeta vacía.

### Comprobaciones previas de Storage

En `feature/separacion-apps` se archivaron las definiciones exactas de `catalogo_lectura` y `catalogo_admin` consultadas en `pg_policies`, y se ajustó la reversión para restaurar el predicado original. Se revisaron la privacidad del bucket, las políticas de Storage, los permisos y RLS de las tablas consultadas, las funciones de autorización y los índices. El plan estimado conserva el uso de índices en Storage y recorre varias tablas de referencias. Falta medirlo con datos representativos y sesiones reales.

El proyecto conectado carecía de ramas de Supabase y no se encontró un servicio local activo. Los 12 escenarios aislados están especificados en la propuesta y pendientes de ejecución. La política alojada continúa vigente. En esta revisión, `flutter analyze` terminó sin incidencias y `flutter test` aprobó las 49 pruebas. [Propuesta de Storage, copia y reversión](propuesta_storage_catalogo.md)

Para la validación controlada en el proyecto actual se prepararon el lote temporal, la secuencia de ejecución, los criterios de reversión inmediata y la limpieza por UUID y ruta. El 30 de noviembre de 2026, una consulta de solo lectura confirmó cero archivos de catálogo y cero referencias. El único objeto de `catalogo` era el marcador previo `admin/productos/.emptyFolderPlaceholder`, fuera del lote. Auth mostró un Admin y dos Clientes activos, los tres con inicio de sesión reciente. Falta la confirmación del responsable sobre el carácter de prueba de las cuentas y la ausencia de dependencias reales, además de la autorización definitiva. [Procedimiento de validación controlada](propuesta_storage_catalogo.md#validación-controlada-en-el-proyecto-alojado)

La validación del lote `QA-STORAGE-20261130-CONTROL` se ejecutó contra Supabase alojado con sesiones reales. El segundo intento validó los tres UUID, roles y estados antes de preparar los datos. Se aplicó únicamente el cambio de `catalogo_lectura` y se revirtió en cuanto falló el escenario 7. La consulta posterior a `pg_policies` coincidió exactamente con la línea base para `catalogo_lectura`, `catalogo_admin` y `personal_propio`.

La limpieza dejó **0 filas** de los 16 UUID inventariados, **0 referencias** de imágenes de producto al prefijo y **0 objetos** del lote en Storage. Se conservaron el marcador de catálogo y la foto personal previa. Las tres cuentas conservaron su rol y estado activo. La ejecución terminó antes de inactivar a Cliente B. Ambos inventarios de ejecución están archivados en `build/qa-storage-control/`, excluido por Git.

`flutter analyze --no-pub` terminó sin incidencias. `flutter test --no-pub --reporter expanded` aprobó las 49 pruebas. La comprobación física con la política candidata quedó pendiente. La matriz de escenarios y evidencia HTTP figura en la propuesta de Storage.

### Cierre provisional de la integración

Cliente y Admin quedan como base funcional para el rediseño. Se conserva la política original de Storage, que permite a una cuenta activa firmar una imagen de borrador si conoce su ruta. La validación de la política candidata se retomará antes de publicar las aplicaciones.

Queda por aclarar el reemplazo de imágenes del escenario 7. La API devolvió HTTP 200, pero la descarga posterior conservó el mismo hash. También quedan pendientes las pruebas con una cuenta inactiva, solicitudes anónimas, acceso a `personal`, imágenes compartidas y la comprobación de ambos flavors en el dispositivo con la política candidata. [Matriz y evidencia](propuesta_storage_catalogo.md#resultado-del-intento-controlado-del-30-de-noviembre-de-2026)

Ejecutar únicamente después de que el responsable autorice las altas, modificaciones y eliminaciones temporales. Usar un entorno de pruebas aislado cuando esté disponible. En el proyecto compartido, los registros temporales publicados serán visibles desde Cliente.

1. Usar tres cuentas existentes y dedicadas a pruebas, una Admin y dos Cliente. Instalar ambos flavors en el mismo Android. Iniciar Cliente A en la app Cliente y Admin en su propia app. Abrir cada módulo antes de crear datos para probar también el regreso a una pantalla ya abierta.
2. Definir un prefijo único como `QA-INTEGRACION-AAAAMMDD-HHMM` y anotarlo en cada título, nombre o SKU disponible. Registrar los UUID de todas las filas creadas, los usuarios de prueba y las rutas exactas de las imágenes. Usar fotos de prueba sin datos personales.
3. Crear categorías de productos y consejos en borrador. Crear un producto con SKU único, un consejo, una especie y un punto. Asociar la especie al punto. Adjuntar una imagen al producto y otra al punto. Confirmar que Cliente no ve las fichas en borrador. Publicar los registros y habilitar sus categorías. Verificar desde Cliente que aparecen al deslizar para actualizar y al volver a cada módulo. Cambiar precio, existencias, contenido, imagen y asociación desde Admin y repetir. Dejar un producto publicado bajo una categoría en borrador para comprobar que la relación también condiciona la visibilidad.
4. Crear una promoción vigente y otra vencida, ambas sobre el producto temporal. Comprobar que solo aparece la vigente en el carrusel, en la lista y en el indicador de Admin. Despublicar el producto o su categoría y volver a actualizar. Confirmar que la promoción desaparece en ambas vistas de Cliente y del indicador.
5. Probar campos vacíos, orden no entero, precio negativo o con tres decimales, fecha final igual o anterior al inicio, coordenadas fuera de rango, imagen con formato no admitido o mayor a 5 MB, nombre de categoría repetido y SKU repetido. Verificar el mensaje, la ausencia de cambios inesperados y el bloqueo del doble toque durante una escritura. La base garantiza unicidad para categorías y SKU, según sus restricciones. Los nombres de otros registros y los títulos de reportes pueden repetirse.
6. Crear desde Cliente A un reporte con el prefijo y anotarlo. Cambiar estado y responder desde Admin. Actualizar el listado de A y comprobar la respuesta. Entrar en Cliente B y comprobar que el reporte de A está ausente. Verificar el rechazo de una cuenta Cliente en Admin y que cerrar sesión en un flavor no cierra la del otro. Realizar verificaciones de permisos directos solo dentro del entorno autorizado y con los registros temporales.
7. Limpiar por UUID y ruta exactos. Eliminar promociones, vínculos punto-especie, productos e imágenes asociadas, consejos, puntos y especies antes de borrar las categorías que referencian. Los reportes no tienen borrado desde las apps. Su limpieza debe quedar a cargo del responsable autorizado, con el UUID y el propietario de prueba comprobados. Eliminar en Storage únicamente las rutas temporales del inventario después de verificar que ninguna ficha las refiere. Registrar cualquier resto y confirmar con consultas de solo lectura que desaparecieron los UUID y rutas del lote. No eliminar cuentas existentes.
