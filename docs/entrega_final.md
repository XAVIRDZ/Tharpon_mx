# Entrega de Tharpon MX 1.0.0

La versión del proyecto es `1.0.0+1`. Antes de distribuir una actualización, coteja el certificado y el código de versión con el canal de distribución existente.

## Comprobaciones del 2 de diciembre de 2026

- El proyecto alojado conectado es el mismo que usan las aplicaciones y no tiene ramas de prueba. La máquina carece de Docker y PostgreSQL. Para validar Storage hace falta una instancia Supabase aislada con Auth y Storage, las seis migraciones base, acceso autorizado para aplicar y revertir la séptima migración y cuentas sintéticas separadas de Cliente activo, Admin activo e inactivo. Se necesita también una segunda cuenta activa para probar el aislamiento personal. Usa exclusivamente fotos sintéticas y la [matriz y reversión](propuesta_storage_catalogo.md). Producción permanece intacta.
- En el LMR LX9 se verificaron ambos paquetes instalados, versión `1.0.0`, código `1` y certificado Android Debug. Esta evidencia corresponde solo a ese teléfono. Un APK con certificado definitivo distinto no podrá actualizar esas instalaciones de prueba. Para el estreno, usa un teléfono de prueba limpio o una instalación de prueba que el responsable decida retirar tras preservar sus datos necesarios. Si hubo distribución previa por otro canal, verifica allí el certificado y el código de versión antes de generar claves.
- `origin/develop` es ancestro del candidato y la simulación con `origin/main` finalizó sin conflictos. La integración y la etiqueta se reservan para después de validar los artefactos.

## Instalación y manuales

- [Configuración y ejecución de Cliente y Admin](../README.md)
- [Manual de Cliente](modulos_cliente.md) y [guía geográfica](modulos_geograficos.md)
- El menú de Admin abre cada gestor. Crea registros como borradores, adjunta y revisa sus fotos, y publícalos cuando estén listos. En Configuración de tienda, guarda y publica el número oficial y prueba el enlace.
- [Estabilización y pruebas](estabilizacion.md), [auditoría](auditoria_seguridad.md) y [correcciones de seguridad y firma](correcciones_seguridad.md)
- [Repositorio en GitHub](https://github.com/XAVIRDZ/Tharpon_mx/tree/feature/redisenio-visual)

## Bloqueantes

1. Ejecutar la matriz de Storage con cuentas sintéticas en una instancia aislada, verificar la reversión y solicitar autorización para producción solo con evidencia satisfactoria.
2. Configurar las firmas definitivas en la máquina de compilación. Las claves se conservan fuera del repositorio y de la entrega.
3. Validar con cuentas de prueba en el teléfono el inicio y recuperación, la actualización desde una instalación compatible, el cierre independiente, las fotos y el reflejo en Cliente de un cambio de Admin. Probar WhatsApp con el número oficial.
4. Generar, verificar e instalar los artefactos firmados. Solicitar aprobación de integración y crear la etiqueta `v1.0.0` únicamente sobre el commit validado.

## Artefactos previstos

Para preparar candidatos firmados de primera distribución, ejecuta `powershell -NoProfile -File .\scripts\compilar-entrega.ps1 -PrepararFirmas`. El asistente crea o reutiliza `tharpon-cliente.jks` y `tharpon-admin.jks` en `%LOCALAPPDATA%\TharponMX\Firmas`, con acceso restringido a la cuenta actual y SYSTEM. Las contraseñas se introducen ocultas y las variables se retiran al terminar cada flavor. Para incorporar almacenes existentes, ejecuta el mismo asistente sin el parámetro.

Conserva un respaldo cifrado de ambos JKS en otro dispositivo seguro y registra sus contraseñas en un gestor separado. Verifica la copia con `keytool -list` y compara sus huellas con `certificados-sha256.txt`. Mantén los JKS fuera de Git y de la carpeta de entrega.

Storage sigue pendiente de validación aislada. Los cuatro archivos firmados son candidatos y su publicación requiere cerrar ese pendiente. El asistente genera `SHA256SUMS.txt` y las huellas públicas de los certificados después de completar ambos sabores.

`Tharpon_MX_Cliente.apk`, `Tharpon_MX_Admin.apk`, `Tharpon_MX_Cliente.aab` y `Tharpon_MX_Admin.aab`. Los APK se instalan en el teléfono; los AAB son para el canal de distribución. La carpeta local debe contener también este índice y la documentación enlazada, sin almacenes de claves ni secretos.

Verifica cada APK con `apksigner verify --print-certs` y `aapt2 dump badging`. Verifica cada AAB con `jarsigner -verify`, revisa el certificado con `keytool -printcert -jarfile` y consulta el manifiesto con `bundletool dump manifest`. Compara la huella con la esperada para el canal correspondiente, y comprueba el ID `com.example.tharpom_mx` o `com.example.tharpom_mx.admin`, versión `1.0.0` y código `1`.

## Recorrido físico pendiente

1. Instala los dos APK firmados en un teléfono de prueba. Si existe una instalación previa con firma y versión compatibles, comprueba primero la actualización conservando los datos.
2. Entra con una cuenta de prueba por flavor, reinicia ambas apps y comprueba que cerrar sesión en una conserva la de la otra. Prueba recuperación en el mismo dispositivo y rechazo de una cuenta Cliente en Admin.
3. En el entorno aislado, publica y retira una ficha con foto sintética desde Admin. Actualiza Cliente y comprueba la visibilidad, su foto personal y el enlace de WhatsApp con un número oficial autorizado. Desde un detalle, verifica que Atrás vuelva al módulo y que desde Inicio solicite doble pulsación para salir.

La medición detallada de rendimiento por módulo es opcional para este cierre si el recorrido físico no revela regresiones. Las ampliaciones funcionales quedan para versiones posteriores.
