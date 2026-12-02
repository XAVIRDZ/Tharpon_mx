# Estabilización de Tharpon MX

## Cobertura

| Área | Evidencia automatizada | Pendiente en teléfono |
| --- | --- | --- |
| Inicio, Clima, Mareas y Mapa | Estados del proveedor, datos ausentes, distinción entre oleaje y nivel del mar, clasificación y agrupación de lugares | Recorrido con Wi-Fi, datos móviles y red interrumpida; teselas y gráficos con proveedores reales |
| Equipo, Productos, Categorías y Promociones | Publicación y vigencia con API simulada, fotos de producto y codificación de WhatsApp | Publicar una ficha de prueba desde Admin, refrescar Cliente y comprobar detalle, imagen y contacto oficial |
| Especies, Consejos y Puntos | Filtros de publicación, relaciones, navegación entre fichas y actualizaciones simuladas | Publicar y retirar contenido de prueba, comprobar fotos firmadas, relaciones y visibilidad |
| Perfil, Capturas, Notas y Reportes | Avatar, formularios, errores recuperables y reportes propios con respuesta administrativa simulada | Guardar una captura con foto, responder un reporte de prueba y comprobar persistencia con las cuentas correspondientes |
| Admin y Configuración de tienda | Menú, permisos de acceso, flujo de fotografías y rechazo de escrituras simulado | Recorrer Dashboard y todos los gestores; guardar configuración con el número oficial y confirmar la apertura en Cliente |
| Sesión y navegación | Restauración, recuperación, degradación o desactivación de cuenta, cierre de diálogos, descarte de formularios y doble Atrás | Sesión expirada, gesto predictivo y regreso tras abrir una app externa |

## Correcciones y alcance

- Las lecturas de consultas compartidas, listados administrativos, configuración de tienda, puntos del mapa y firma de fotografías tienen un límite de espera de 20 segundos en la interfaz. El vencimiento permite reintentar y no cancela la petición de transporte.
- Las recargas repetidas de una consulta compartida y de los puntos del mapa reutilizan la operación en curso. Se mantienen las escrituras y las políticas existentes.
- Se cotejaron las seis versiones de migración locales con el historial alojado. Coinciden, incluida `20261202053221_configuracion_whatsapp`.
- El recurso anterior `assets/estados/carga.svg` no tiene referencias explícitas en el código actual. Se conserva durante esta estabilización.
- La [línea base en profile](diseno/sistema_visual/medicion_profile.md) permite comparar el arranque. La muestra de fotogramas es insuficiente para atribuir costes a mapa, gráficas, fotografías o transiciones. Queda pendiente una traza autenticada en ambos flavors.
