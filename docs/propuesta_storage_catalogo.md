# Propuesta de política para imágenes del catálogo

El bucket `catalogo` es privado. La política `catalogo_lectura` actual autoriza a las cuentas activas a leer objetos de todo el bucket. La política separada `catalogo_admin` autoriza todas las operaciones a administradores activos. La propuesta cambia solo `catalogo_lectura` y aprovecha las relaciones y RLS de las tablas públicas. La política de `personal` sigue usando el propietario de la carpeta.

## Copia de las políticas originales

Consulta de `pg_policies` del 30 de noviembre de 2026. Ambas políticas están en `storage.objects` y la copia conserva las expresiones devueltas por PostgreSQL.

```text
policyname: catalogo_lectura
permissive: PERMISSIVE
roles: {authenticated}
cmd: SELECT
qual: ((bucket_id = 'catalogo'::text) AND (( SELECT privado.activo() AS activo) OR ( SELECT privado.es_admin() AS es_admin)))
with_check: null

policyname: catalogo_admin
permissive: PERMISSIVE
roles: {authenticated}
cmd: ALL
qual: ((bucket_id = 'catalogo'::text) AND ( SELECT privado.es_admin() AS es_admin))
with_check: ((bucket_id = 'catalogo'::text) AND ( SELECT privado.es_admin() AS es_admin))
```

La tercera política de `storage.objects`, `personal_propio`, se limita al bucket `personal`, a la carpeta del usuario autenticado y a cuentas activas. En el inventario de políticas de la tabla no apareció otra que habilite lectura o escritura en `catalogo`. Los dos buckets tienen `public = false`. La revisión se limita a RLS y a la configuración del bucket. El acceso con credenciales privilegiadas, enlaces firmados y cachés se describe más abajo.

Las tablas de las subconsultas tienen RLS activa y conceden `SELECT` a `authenticated`. El rol `anon` carece de ese permiso. Las políticas de lectura requieren un perfil activo, publicación y las relaciones o la vigencia que correspondan. Las escrituras del catálogo dependen de políticas Admin con `USING` y `WITH CHECK` basados en `privado.es_admin()`.

`privado.activo()` y `privado.es_admin()` comprueban `auth.uid()` y un perfil activo en `public.perfiles`. La segunda exige además `rol = 'admin'`. Ambas son `STABLE SECURITY DEFINER`, con `search_path` vacío, propietario `postgres` y ejecución concedida a `authenticated` y al propietario.

Los roles de aplicación Cliente y Admin comparten el rol de base de datos `authenticated`, que tiene permisos de columna INSERT y UPDATE sobre las cinco referencias de imagen. RLS exige un perfil Admin activo para usar esos permisos. `anon` carece de ambos permisos. `authenticated` tampoco puede insertar ni actualizar `perfiles.rol` o `perfiles.activo`. El catálogo de funciones `SECURITY DEFINER` en `public` y `privado` mostró únicamente las dos funciones booleanas ejecutables por `authenticated`. El trigger `privado.nuevo_usuario()` carece de permiso de ejecución directa para ese rol. La verificación por API con sesiones reales está en el escenario 6.

## Aplicación propuesta

```sql
begin;
alter policy catalogo_lectura on storage.objects
  to authenticated
  using (
    bucket_id = 'catalogo'
    and (select privado.activo())
    and (
      exists (
        select 1 from public.imagenes_productos i
        join public.productos p on p.id = i.producto_id
        join public.categorias_productos c on c.id = p.categoria_id
        where i.ruta = storage.objects.name and p.publicado and c.publicado
      )
      or exists (
        select 1 from public.promociones o
        join public.productos p on p.id = o.producto_id
        join public.categorias_productos c on c.id = p.categoria_id
        where o.banner_path = storage.objects.name
          and o.publicado and p.publicado and c.publicado
          and now() between o.inicio and o.fin
      )
      or exists (
        select 1 from public.especies e
        where e.imagen_path = storage.objects.name and e.publicado
      )
      or exists (
        select 1 from public.puntos_pesca p
        where p.imagen_path = storage.objects.name and p.publicado
      )
      or exists (
        select 1 from public.consejos t
        join public.categorias_consejos c on c.id = t.categoria_id
        where t.imagen_path = storage.objects.name and t.publicado and c.publicado
      )
    )
  );
commit;
```

Las rutas existentes conservan el acceso si coinciden exactamente con el nombre en Storage y alguna ficha que las referencia sigue visible. Una promoción solo habilita su banner durante su vigencia y con el producto y la categoría publicados. Si un archivo se comparte entre una ficha publicada y un borrador, la ficha publicada sigue autorizando ese objeto. Las fotos exclusivas de borradores requieren rutas distintas. Los archivos huérfanos, URLs absolutas y rutas sin coincidencia requieren revisión antes del despliegue. La política se evalúa también al listar objetos, por lo que conviene medir el impacto de las subconsultas si crece el catálogo.

`catalogo_admin` sigue autorizando la lectura de borradores, la carga, el reemplazo y la eliminación para administradores activos. La política propuesta concede solamente SELECT. Se debe mantener el bucket privado y verificar que ninguna política adicional conceda las operaciones de escritura a clientes.

## URLs y validación

El inventario inicial encontró cero objetos en `catalogo` y cero referencias a imágenes de catálogo, incluidas URLs absolutas, públicas o firmadas guardadas. En la revisión previa a la aplicación hubo cero referencias y un marcador de carpeta sin referencia, fuera del lote cerrado. Supabase aceptó un `EXPLAIN` de la expresión propuesta. Queda pendiente evaluar su resultado bajo sesiones reales en un entorno de prueba.

Las URLs firmadas existentes pueden seguir siendo válidas en origen hasta su expiración. La app solicita 300 segundos. Las firmas emitidas por otros consumidores pueden tener vigencias distintas. Los metadatos y referencias de catálogo no permiten inventariar todas las firmas que se emitieron. Smart CDN, si está activo, puede entregar una copia en caché incluso después de expirar el enlace. La caché del endpoint autenticado también puede conservar respuestas autorizadas antes del cambio. Los archivos descargados pueden persistir en los dispositivos. Una revocación de clave de firma afecta a todo el proyecto y necesita aprobación aparte.

Las claves S3 de servidor tienen acceso independiente de RLS. Verificar su inventario en Storage → S3 y revisar proxies o exportaciones externas si el proyecto los usa. Esta auditoría no inspeccionó credenciales S3, proxies externos ni registros de emisión de firmas.

Antes de aplicar, comprobar las referencias relativas existentes y sus coincidencias en Storage. Tras aplicar en un entorno de prueba, comprobar mediante sesiones reales la firma y descarga de una imagen publicada, el rechazo de una foto exclusiva de un borrador, la pérdida de acceso al vencer una promoción, la conservación de la gestión Admin y el rechazo de subidas, cambios y borrados desde Cliente. Repetir con una cuenta inactiva y una solicitud anónima. Comparar una firma emitida antes del cambio con una solicitud nueva para separar la expiración de la evaluación de RLS.

## Índices y rendimiento

`pg_indexes` mostró índices por claves primarias y por relaciones como `producto_id` y `categoria_id`. Ninguno cubre directamente `imagenes_productos.ruta`, `promociones.banner_path` ni `imagen_path` en especies, puntos de pesca o consejos. Storage ya tiene índices con `bucket_id` y `name`.

El `EXPLAIN` de solo lectura usó un recorrido de índice sobre los objetos, claves primarias para algunas uniones y recorridos secuenciales en las tablas de referencias. El costo estimado de la raíz fue 103.18 unidades del planificador. La consulta reprodujo el predicado como filtro desde el conector con privilegios de diagnóstico. Con cero referencias de catálogo, el resultado no mide latencia ni el costo completo bajo RLS con una sesión Cliente. La propuesta no incluye índices nuevos. En el entorno aislado conviene medir acceso a un objeto y listado con un volumen representativo usando `EXPLAIN (ANALYZE, BUFFERS)` bajo el rol de aplicación, y comparar antes de considerar índices en las rutas.

## Pruebas en un entorno aislado

Pendientes los 12 escenarios. El conector solo mostró el proyecto alojado y ninguna rama de Supabase. La comprobación local no encontró un servicio de Supabase activo. Para esta fase se necesitan un entorno separado, cuentas de prueba reales de Cliente activo, Admin activo y usuario inactivo, y datos y objetos temporales identificables. Usar tokens de sus sesiones para las llamadas autenticadas.

| Escenario | Evidencia esperada |
| --- | --- |
| 1. Imagen publicada | Cliente activo puede emitir una firma nueva y descargar el objeto. |
| 2. Imagen exclusiva de un borrador | Cliente activo no puede emitir una firma nueva ni descargar mediante el endpoint autenticado. |
| 3. Categoría despublicada | Cliente activo pierde acceso nuevo a la foto del producto aunque el propio producto siga publicado. |
| 4. Promoción vencida | Cliente activo no puede emitir una firma nueva del banner exclusivo de esa promoción. |
| 5. Imagen huérfana | Cliente activo no puede consultarla ni firmarla. |
| 6. Escrituras de Cliente | Las operaciones de subir, reemplazar y borrar objetos administrativos se rechazan. También se comprueba el rechazo de crear o cambiar una referencia de imagen administrativa. |
| 7. Admin activo | Puede leer, firmar, subir, reemplazar y borrar imágenes de publicaciones y borradores. |
| 8. Cuenta inactiva | Una sesión de usuario inactivo no obtiene acceso nuevo. |
| 9. Solicitud anónima | Una solicitud sin sesión no obtiene acceso a un objeto conocido del bucket privado. |
| 10. Bucket personal | El titular activo conserva las operaciones sobre su carpeta y otra cuenta carece de acceso. |
| 11. Imagen compartida | Si hay una referencia publicada y accesible, Cliente puede consultarla aunque exista también una referencia desde un borrador. Al retirar la última referencia visible, las solicitudes nuevas se rechazan. |
| 12. Firma anterior | Guardar localmente una firma de prueba emitida antes del cambio y comparar su respuesta con una firma nueva sobre el mismo objeto. Registrar caducidad y respuesta de caché por separado. |

Comprobar respuestas de API y estado final de los objetos y referencias. Usar rutas distintas para los casos exclusivos y limpiar los datos temporales por UUID y ruta. La evidencia previa de Flutter, integración móvil y `EXPLAIN` pertenece a la revisión anterior y no acredita estos casos bajo la política propuesta.

## Validación controlada en el proyecto alojado

La revisión de solo lectura del 30 de noviembre de 2026 encontró que `catalogo` sigue privado, con cero archivos y cero referencias de catálogo. Existe un objeto de metadatos para la carpeta vacía `admin/productos/.emptyFolderPlaceholder` (UUID `fb7f457b-8fd2-47c5-951e-b45d4ec5186a`). Es parte de la línea base y queda fuera del lote temporal. `personal` sigue privado y contiene un archivo previo ajeno al lote.

Hay un Admin y dos Clientes activos. Las tres cuentas registran inicio de sesión en los últimos 30 días y al menos una sesión cuya fecha de vencimiento, si está configurada, todavía no ha pasado. Estos agregados no identifican las cuentas como QA ni descartan consumidores externos. Antes de iniciar se necesita confirmación del responsable de que las tres cuentas son dedicadas a pruebas y de que ni usuarios reales ni integraciones dependen de este proyecto durante la ejecución. También se necesita autorización definitiva para el cambio, el lote y la desactivación temporal del Cliente B de QA con restauración posterior. Si cambia la línea base o aparece una dependencia, detenerse antes de escribir.

### Lote temporal propuesto

Prefijo `QA-STORAGE-20261130-CONTROL`. Usar rutas de catálogo bajo `qa/QA-STORAGE-20261130-CONTROL/` y una ruta personal bajo `<uuid-cliente-a>/QA-STORAGE-20261130-CONTROL/`. Reservar rutas y títulos antes de escribir y comprobar que estén libres. Registrar el UUID y la ruta exacta de cada elemento en un inventario local. Usar imágenes sintéticas pequeñas y guardar las credenciales y firmas solo en la sesión de prueba.

| Datos temporales | Escenarios |
| --- | --- |
| Dos categorías de productos, una publicada y otra despublicada. Tres productos, uno publicado bajo la primera categoría, un borrador bajo la primera y un publicado bajo la segunda. Cuatro referencias de producto a `publicada.png`, `borrador.png`, `categoria-oculta.png` y otra desde el borrador a `publicada.png`. | 1, 2, 3, 6 y 11 |
| Dos promociones publicadas del producto visible, una vigente con `banner-vigente.png` y una cuyo fin ya pasó con `banner-vencido.png`. | 4 y verificación positiva de promociones |
| Una especie, un punto de pesca y una categoría de consejos con un consejo, todos publicados, con `especie.png`, `punto.png` y `consejo.png`. | Verificación positiva de las demás ramas de lectura |
| `huerfana.png`, sin referencias. Reservar `admin-ciclo.png` para subir, reemplazar y borrar desde Admin, y `cliente-denegado.png` para el intento de subida desde Cliente. Reservar un UUID para un intento controlado de insertar una referencia. Estas reservas permiten limpiar cualquier escritura que llegue a pasar por error. | 5, 6 y 7 |
| Un archivo `personal.png` creado por Cliente A. Cliente B prueba el acceso ajeno mientras está activo y luego prueba catálogo con su perfil temporalmente inactivo y su propia sesión. Probar también una solicitud anónima. | 8, 9 y 10 |
| Una firma de corta duración sobre `borrador.png`, emitida desde Cliente A antes del cambio. Usar solo el objeto sintético y registrar el tiempo de emisión y expiración, sin guardar la URL. | 12 |

### Ejecución y recuperación

1. Tras la autorización, repetir las comprobaciones de dependencias, objetos, referencias y políticas. Comparar todas las filas de `pg_policies` sobre `storage.objects` con la copia y tener abierto el bloque de reversión. Verificar que las sesiones reales de Admin, Cliente A y Cliente B estén disponibles antes de preparar el lote. Si no hay forma de ejecutar las pruebas de API y borrar los archivos por sus rutas exactas con las sesiones autorizadas, detenerse.
2. Preparar el lote con la política original. Usar la sesión Admin para el catálogo y la de Cliente A para su objeto personal. Verificar las referencias, la lectura publicada, la lectura exclusiva del borrador con la política inicial y la emisión de la firma anterior. Confirmar que se puede consultar el catálogo desde ambas apps. La prueba del usuario inactivo se habilita después de la comprobación entre cuentas activas.
3. Aplicar solo el bloque `ALTER POLICY catalogo_lectura` de esta propuesta. Volver a consultar `pg_policies` y verificar que el único cambio sea su predicado. Ejecutar los 12 escenarios de la matriz, con la clave publicable y tokens de sesiones reales o una solicitud sin sesión para el caso anónimo. En los casos de escritura denegada y retiro de la referencia publicada, confirmar el estado de los objetos y referencias además de los códigos HTTP. Probar permisos nuevos con firmas nuevas y separar el efecto de caché al evaluar enlaces emitidos antes. Usar los APK existentes para verificar catálogo Cliente y gestión Admin, incluido `personal` en su sesión correspondiente.
4. Considerar críticos tanto un acceso o escritura nueva indebida como un rechazo incorrecto de acceso publicado, gestión Admin o acceso personal del titular. Una prueba crítica inconclusa que impida confirmar seguridad o funcionamiento también obliga a detener la validación. Revertir de inmediato con el bloque de esta propuesta, comparar las dos políticas con la copia y repetir las comprobaciones de lectura del catálogo y acceso a `personal`. El tiempo de validez de una firma o de una respuesta en caché se registra como evidencia separada. Si una firma indebida se emitió sobre un objeto temporal, eliminar ese objeto por su ruta exacta mediante Storage y verificar que deje de estar disponible, considerando la propagación de caché.
5. Restaurar el valor original de `activo` de Cliente B de QA, si se cambió. Tanto si la política supera las pruebas como si se revierte, limpiar por UUID las filas temporales y por ruta exacta los objetos del inventario con Storage API, usando la cuenta autorizada del bucket. Comprobar dependencias antes de borrar filas que puedan producir cascadas. Verificar que no queden referencias, objetos ni marcadores del prefijo de prueba y que se conserven el marcador de la línea base y el archivo personal previo. Registrar cada resultado, ejecutar `flutter analyze` y `flutter test`, y actualizar la auditoría.

Los riesgos principales son la pérdida de visibilidad por una referencia que no coincida con la ruta real, el acceso temporal a través de firmas anteriores o caché, una dependencia externa sin confirmar y la exposición breve de fichas sintéticas si alguien usa el proyecto durante la prueba. Usar una ventana acordada y conservar la reversión lista. Supabase documenta que los permisos se comprueban al emitir una firma, que ciertas respuestas en caché pueden superar la expiración del enlace y que el borrado de objetos se realiza mediante Storage API. [Control de acceso](https://supabase.com/docs/guides/storage/security/access-control) · [Smart CDN](https://supabase.com/docs/guides/storage/cdn/smart-cdn) · [Borrado en Storage](https://supabase.com/docs/guides/storage/management/delete-objects)

El responsable confirmó que las tres cuentas son de prueba y que el proyecto carece de dependencias reales durante la ventana. Autorizó el lote, el cambio exclusivo de `catalogo_lectura`, la inactivación temporal de Cliente B y la reversión si falla una comprobación crítica. La línea base coincide con la copia de las políticas y el lote todavía está vacío. La primera conexión mediante el asistente local validó Admin, pero Auth rechazó el ingreso de Cliente A con HTTP 400. La fase de datos y aplicación queda detenida hasta validar las tres sesiones. Las credenciales se introducen únicamente en la terminal local.

## Reversión

Tras una aplicación autorizada, la reversión restaura exactamente el predicado anterior de `catalogo_lectura` y el rol `authenticated`. `ALTER POLICY` conserva el comando SELECT, el carácter PERMISSIVE y la ausencia de `WITH CHECK`. La reversión vuelve a permitir el acceso a fotos de borradores a cuentas activas.

```sql
begin;
alter policy catalogo_lectura on storage.objects
  to authenticated
  using (((bucket_id = 'catalogo'::text) AND
    ((SELECT privado.activo() AS activo) OR (SELECT privado.es_admin() AS es_admin))));
commit;
```

Después de revertir, consultar `pg_policies` y comparar `permissive`, `roles`, `cmd`, `qual` y `with_check` de ambas políticas con la copia anterior. Repetir las comprobaciones de lectura de Cliente activo, gestión de Admin y acceso al bucket personal.

[Control de acceso de Storage](https://supabase.com/docs/guides/storage/security/access-control) · [Buckets privados y acceso](https://supabase.com/docs/guides/storage/buckets/fundamentals) · [Entrega de archivos y firmas](https://supabase.com/docs/guides/storage/serving/downloads) · [Smart CDN](https://supabase.com/docs/guides/storage/cdn/smart-cdn) · [Autenticación S3](https://supabase.com/docs/guides/storage/s3/authentication).

## Resultado del intento controlado del 30 de noviembre de 2026

Las tres cuentas se autenticaron con su UUID y rol esperado antes de las escrituras. Se aplicó exclusivamente `catalogo_lectura`. Se usaron sesiones reales de QA y la clave publicable.

| Escenario | Resultado | Evidencia |
| --- | --- | --- |
| 1. Lectura publicada | Aprobado | Descarga y firma HTTP 200. Firmas de especie, promoción vigente, consejo y punto HTTP 200. |
| 2. Borrador exclusivo | Aprobado | Descarga y firma HTTP 400. |
| 3. Categoría despublicada | Aprobado | Descarga y firma HTTP 400. |
| 4. Promoción vencida | Aprobado | Descarga y firma HTTP 400. |
| 5. Imagen huérfana | Aprobado | Descarga y firma HTTP 400. |
| 6. Escrituras de Cliente | Aprobado | Subida y reemplazo HTTP 400. Alta de referencia HTTP 403. Borrado y edición HTTP 200 sin cambios. Se comprobó que el contenido y la referencia siguieran intactos. |
| 7. Gestión Admin | Falló la verificación | Firmas de imágenes publicadas y en borrador, subida, reemplazo y borrado HTTP 200. Firma tras borrar HTTP 400. La descarga posterior al reemplazo no mostró un hash distinto. |
| 8. Cuenta inactiva | Pendiente | La ejecución se detuvo antes de cambiar el estado de Cliente B. |
| 9. Solicitud anónima | Pendiente | Ejecución detenida tras el escenario 7. |
| 10. Bucket personal | Pendiente | Ejecución detenida tras el escenario 7. |
| 11. Imagen compartida | Pendiente | Ejecución detenida tras el escenario 7. |
| 12. Firmas anteriores y nuevas | Aprobado | La firma anterior seguía vigente tras 74 segundos y devolvió HTTP 200 con caché MISS. La nueva firma del mismo borrador devolvió HTTP 400. |

El HTTP 200 del reemplazo acredita la respuesta del servicio. El hash igual deja sin verificar el contenido final. La evidencia disponible no distingue una lectura en caché de un reemplazo que no cambió los bytes. Para un nuevo intento, registrar primero que los dos archivos sintéticos tengan hashes distintos, registrar los estados de ambas descargas y confirmar el contenido tras el reemplazo con una nueva solicitud y evidencia de caché. La comprobación de ambos flavors en el teléfono con la política candidata sigue pendiente.

La política original se conserva durante el rediseño. La validación definitiva se retomará antes de publicar las aplicaciones, con el escenario 7 por esclarecer y los escenarios 8 a 11 y la comprobación física aún pendientes.

Se restauró inmediatamente la definición original de `catalogo_lectura` mediante el SQL de reversión de este documento. La consulta posterior a `pg_policies` coincidió exactamente con las tres políticas de línea base. El SQL candidato permanece como propuesta. Con la política original, la comprobación de línea base mostró que una cuenta activa podía emitir una firma para la imagen de un borrador si conocía su ruta.

Supabase confirmó cero objetos del lote, cero referencias de imágenes de producto al prefijo y cero filas de los UUID inventariados. El marcador de catálogo y la foto previa en `personal` siguen presentes. Los roles y el estado activo de las tres cuentas coinciden con la línea base. Se archivaron ambos intentos en `build/qa-storage-control/`.
