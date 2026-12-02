# Línea base de rendimiento en Android

Medición en LMR LX9 con Android 12 (API 31), ARM64 y APK profile. Tres arranques en frío de proceso mediante `adb shell am start -S -W`. `TotalTime` corresponde al arranque que informa Android. La memoria procede de `dumpsys meminfo`, inmediatamente después del tercer arranque.

| Flavor | Arranques (ms) | Mediana (ms) | PSS (KiB) | RSS (KiB) |
| --- | --- | ---: | ---: | ---: |
| Cliente | 1236, 1182, 1176 | 1182 | 561824 | 695580 |
| Admin | 1240, 1171, 1183 | 1183 | 392538 | 527492 |

`dumpsys gfxinfo` registró un solo fotograma por flavor. Para evaluar las transiciones de Flutter hace falta una captura del timeline en modo profile durante un recorrido de módulos. También quedan por medir la memoria tras el recorrido, las solicitudes repetidas, la caché de fotografías, las reconstrucciones y el coste del fondo, el mapa y las gráficas.

Estas cifras son una línea base. No se cambió el código de rendimiento a partir de una muestra de arranque ni se calculó una mejora antes/después.
