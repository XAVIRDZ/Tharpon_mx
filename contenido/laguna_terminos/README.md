# Guía de Laguna de Términos

Consulta documental del **30 de noviembre de 2026**. La carga incluye 12 fichas, 30 artículos en seis categorías existentes, cuatro sectores lagunares y 34 vínculos zona–especie. `catalogo.json` y `consejos.json` contienen la redacción original. `evidencia.json` registra un ejemplar de evidencia documental por combinación de especie y sector y la procedencia de cada fotografía.

La presencia regional se basa en los muestreos históricos compilados por Paz-Ríos y Sosa-López. Cada punto es uno de los cuatro centroides generalizados por el estudio. Los nombres de sector son etiquetas editoriales basadas en su posición relativa. Los registros permiten sustentar presencia histórica por sector. La abundancia actual y el acceso físico a cada centroide quedan fuera de lo que esos datos acreditan. [Artículo científico](https://doi.org/10.3897/BDJ.9.e65317) · [GBIF](https://doi.org/10.15468/c453kt) · [Inventario complementario de CONABIO](https://www.snib.mx/iptconabio/resource?r=SNIB-LH002-LH0021705F-peces-SIB.2017.07.05&v=1.10)

Cada marcador se identifica como **Zona ambiental**. Sus fichas explican que hace falta verificar acceso, zonificación y condiciones con las autoridades antes de cualquier visita o actividad. El programa de manejo y la ficha de CONANP son el punto de partida para esa comprobación. La normativa general se documenta con la NOM y el trámite de CONAPESCA. Las fichas de lisa añaden la referencia particular de la Carta Nacional Pesquera. [CONANP](https://simec.conanp.gob.mx/informacion/ficha/118) · [Programa de manejo](https://www.conanp.gob.mx/que_hacemos/pdf/programas_manejo/lagunaterminos.pdf) · [NOM en el DOF](https://dof.gob.mx/normasOficiales.php?codp=5256&view=si) · [Carta Nacional Pesquera](https://dof.gob.mx/nota_detalle_popup.php?codigo=5696337) · [CONAPESCA](https://www.gob.mx/conapesca/documentos/conapesca-01-016-pesca-deportivo-recreativa?state=published)

Las imágenes son ilustrativas de cada especie. Pueden proceder de observaciones fuera de Campeche. El manifiesto registra autoría, licencia, observación, enlace del archivo y fecha de consulta. Mantén ese crédito al republicar o sustituir una imagen. [Licencias de iNaturalist](https://www.inaturalist.org/pages/help#license)

## Esquema e integración

- La carga reutilizó seis categorías publicadas. `Técnicas` agrupa conceptos básicos y `Especies` agrupa identificación. El [inventario de importación](inventario_importacion.json) conserva los identificadores y el estado verificado.
- Los vínculos con Mapa usan `puntos_especies`. La migración `20261201012120_relaciones_guia_especies` añadió las relaciones con consejos y categorías de equipo. Consulta y edita estos vínculos desde **Admin → Especies → Acciones del registro → Consejos y equipo relacionados**. El panel de Cliente abre los catálogos filtrados por esas relaciones. Mapa muestra únicamente zonas publicadas asociadas a la especie.
- Los campos de descripción, hábitat, recomendaciones y contenido conservan las secciones y fuentes como texto editable. Las imágenes se sirven desde el bucket privado `catalogo`, mediante las rutas firmadas que ya usa la app. Sustituir una imagen desde Admin requiere actualizar su crédito en la ficha.

## Equipo educativo y técnicas

El equipo educativo se lee de **Admin → Especies → Editar → Recomendaciones**. En el bloque `Equipo educativo`, escribe una recomendación por línea con la etiqueta seguida de dos puntos. Las etiquetas iniciales son `Caña`, `Carrete`, `Línea`, `Líder`, `Señuelos` y `Accesorios`. Separa los bloques con una línea vacía. Usa `Técnicas por especie`, `Conservación` y `Normativa` para sus respectivas secciones, y `Fuentes · consulta AAAA-MM-DD` seguido de una URL por línea para la bibliografía.

Los artículos específicos se editan en **Admin → Consejos** y se vinculan desde las acciones de Especies. Las recomendaciones explican clases y características del equipo con independencia del inventario comercial. Las fuentes extranjeras sustentan conceptos y biología; la normativa aplicable se verifica con fuentes mexicanas. [Florida Fish and Wildlife Conservation Commission](https://myfwc.com/fishing/basics/) · [DOF](https://dof.gob.mx/normasOficiales.php?codp=5256&view=si)

## Preparación local

Desde la raíz del repositorio, con Node.js 22 o posterior:

```powershell
node contenido/laguna_terminos/preparar.mjs
node contenido/laguna_terminos/preparar.mjs --fotos "$env:TEMP/tharpon-fotos.json"
node contenido/laguna_terminos/preparar.mjs --simular "$env:TEMP/tharpon-simular.sql"
node contenido/laguna_terminos/preparar.mjs --preparar-importacion "$env:TEMP/tharpon-importar.sql"
```

`--simular` genera una transacción de prueba con `ROLLBACK` y omite la comprobación de Storage para permitir la prueba local. Contra una base **local** con el esquema del proyecto, ejecuta `psql -X -v ON_ERROR_STOP=1 -f "$env:TEMP/tharpon-simular.sql"` con la conexión local configurada en el entorno. `--preparar-importacion` solo crea un archivo local. El SQL generado comprueba que existan los objetos de las especies nuevas antes de crear sus registros.

## Importación aprobada

`--cargar-contenido` genera la carga usada para los registros publicados y los borradores. Los UUID estables y las comprobaciones de identidad reutilizan filas existentes. Una identidad ambigua detiene la transacción. `--relaciones` genera la carga aditiva de vínculos para un esquema con la migración instalada.

Para finalizar desde PowerShell, usa la configuración pública de `.env.android.json` y ejecuta desde la raíz:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\contenido\laguna_terminos\importar-admin.ps1
```

El asistente solicita una sesión de usuario Admin, comprueba las filas y sus vínculos, sube los JPEG que faltan y verifica por SHA-256 cada descarga. Enlaza y publica los borradores aprobados después de verificar todos los archivos. Puedes ejecutar de nuevo el mismo comando para continuar una carga interrumpida.

Si los JPEG se subieron manualmente, también puedes generar la transacción SQL que enlaza y publica las especies:

```powershell
node contenido/laguna_terminos/preparar.mjs --publicar-fotos "$env:TEMP/tharpon-publicar-fotos.sql"
```

Ejecútala desde una sesión administrativa de base de datos, fuera de Flutter. Comprueba nombre, tipo MIME, tamaño y ETag de cada objeto antes de publicar su ficha. Solo finaliza los borradores de esta carga cuyo texto sigue coincidiendo con la versión aprobada. En la ficha pública conserva la presencia regional. Las coordenadas y registros por sector quedan en el inventario de evidencia y en las zonas en borrador hasta revisar el acceso.
