# Entrega de Tharpon MX 1.0.0

La versión del proyecto es `1.0.0+1`. Antes de distribuir una actualización, coteja el certificado y el código de versión con el canal de distribución existente.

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

Con claves definitivas y tras cerrar el bloqueo de Storage, ejecuta `powershell -NoProfile -File .\scripts\compilar-entrega.ps1`. El asistente solicita ruta, alias y contraseñas de ambos sabores en una ejecución. Las contraseñas se introducen ocultas y las variables se retiran al terminar cada flavor.

`Tharpon_MX_Cliente.apk`, `Tharpon_MX_Admin.apk`, `Tharpon_MX_Cliente.aab` y `Tharpon_MX_Admin.aab`. Los APK se instalan en el teléfono; los AAB son para el canal de distribución. La carpeta local debe contener también este índice y la documentación enlazada, sin almacenes de claves ni secretos.

La medición detallada de rendimiento por módulo es opcional para este cierre si el recorrido físico no revela regresiones. Las ampliaciones funcionales quedan para versiones posteriores.
