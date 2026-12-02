# Sistema visual de Tharpon MX

Flutter aplica `TemaApp.oscuro` desde `MaterialApp`. El tema define Inter, jerarquía de texto, superficies, controles Material, iconos y contraste de la barra del sistema. `ColoresApp` contiene la paleta y `MedidasApp` centraliza geometría. La tipografía Inter Regular y Bold se distribuye localmente en `assets/fonts/` con su licencia SIL OFL. [Inter 4.1](https://github.com/rsms/inter/releases/tag/v4.1)

| Uso | Color |
| --- | --- |
| Fondo principal | `#2A2A2A` |
| Tarjetas | `#191919` |
| Superficies secundarias | `#262626` |
| Selección | `#3A3A3A` |
| Texto principal y logotipo claro | `#F5F5F5` |
| Texto secundario | `#BEBEBE` |
| Etiquetas e iconos | `#C3C3C3` |
| Panel de navegación y avisos | `#1E1E1E` |
| Opciones del menú | `#242424` |
| Acción secundaria y de cierre | `#303030` |
| Acción principal | `#E0E0E0` |
| Éxito y requisitos cumplidos | `#67D49B` |
| Errores y discrepancias | `#EF8585` |

## Componentes

En el rediseño de Inicio, `TarjetaResumen` compone `TarjetaApp` con etiqueta, icono, contenido y un acceso opcional al módulo. Las tarjetas de Clima y Mareas pasan de dos columnas a una según el ancho y la escala del texto. Mapa conserva el conteo real de puntos publicados y distingue carga, error y lista vacía. Las tarjetas usan la escala tipográfica compartida y las transiciones de `MovimientoApp` respetan el ajuste de movimiento reducido.

Inicio utiliza el PNG original en el encabezado y conserva controles táctiles de 48 puntos con un icono visual más compacto. Clima usa el código del proveedor para elegir el icono. La tarjeta de mar presenta la altura del oleaje por separado de la serie horaria de nivel medio del mar. Esa gráfica no representa horarios de pleamar o bajamar. Mapa utiliza la misma configuración de teselas del módulo completo y solo dibuja marcadores con coordenadas publicadas válidas. Promociones consulta el repositorio de Cliente y usa las imágenes del catálogo cuando están disponibles.

Las imágenes `assets/inicio/canas-carretes.jpg` y `assets/inicio/senuelos-accesorios.jpg` se generaron para Tharpon MX. Son imágenes editoriales de las categorías de Equipo.

### Dark Liquid Glass

`FondoCristal` se instala sobre el navegador común de Cliente y Admin. Las pantallas heredan un Scaffold transparente y las barras se funden con el fondo. Las curvas difuminadas imitan corrientes de agua con luces metálicas. Se pintan en una capa aislada que se desplaza hasta ocho puntos a 10 actualizaciones por segundo. El desplazamiento se pausa cuando la app pierde el primer plano y se desactiva con movimiento reducido.

`TemaApp` define las superficies translúcidas de Material, los estados de interacción y la alternativa de alto contraste. `TarjetaApp` añade un reflejo doble de borde sin desenfoque por elemento. Los menús y diálogos nativos usan el tratamiento ligero del tema. El menú flotante de Cliente y el diálogo de cierre usan `SuperficieCristal` con desenfoque limitado a su contorno. El alto contraste omite ese filtro y los indicadores compartidos usan una versión estática con movimiento reducido.

`PortadaModulo` aplica el lenguaje de Inicio a las pantallas de acceso, condiciones marítimas, catálogo, mapa, archivo personal y administración. Combina una superficie compartida, un icono contextual y una entrada que respeta movimiento reducido. Equipo y Promociones reutilizan las fotografías editoriales de Inicio. Las fichas usan la fotografía real del registro cuando existe y un icono contextual en su ausencia.

En Cliente, Clima y Mareas agrupan la ubicación y la actualización en su portada. Las gráficas permiten seleccionar una hora y consultar su lectura. El mapa reúne los controles sobre la cartografía y los puntos se abren en un panel flotante, igual que los consejos. Equipo y Especies comparten una galería que ajusta sus columnas al espacio y al tamaño del texto. Equipo usa fotografías de producto y de promoción cuando están disponibles. Perfil reúne el avatar y los datos de cuenta, y la bitácora muestra las capturas como una galería personal.

En Admin, las métricas del panel se adaptan al ancho y a la escala tipográfica. La actividad de reportes muestra el total del período y barras con lecturas por día cuando hay datos suficientes. El menú superior mantiene el acceso lateral y al perfil administrativo. Los listados muestran datos propios de cada módulo y distinguen los estados con texto e iconos. Los filtros se distribuyen en varias líneas cuando falta ancho. Los editores agrupan los campos por propósito y conservan las acciones de respuesta, borrador y publicación. La galería reutiliza las tarjetas fotográficas de Cliente y permite revisar la imagen elegida antes de guardarla. Los diálogos administrativos usan la superficie de cristal y las duraciones de movimiento compartidas.

El fondo y los reflejos siguen el Inicio aprobado. Las referencias complementarias se aplican al tratamiento de capas, las transiciones, el menú adaptable y la jerarquía de acciones. [Figma](https://help.figma.com/hc/en-us/articles/360041488473-Apply-effects-to-layers) · [MotionSites.ai](https://motionsites.ai/) · [Navbar Gallery](https://navbar.gallery/) · [CTA Gallery](https://www.cta.gallery/)

- `controles_app.dart` ofrece `BotonPrincipal` con icono opcional, `BotonSecundario`, `CampoApp` con configuración para texto, correo y contraseña, `TarjetaApp`, `EncabezadoApp` y el diálogo `confirmarAccion`. Usa `IconButton` con `tooltip` para acciones de icono que no tienen texto visible. Conserva los estados de interacción de Material.
- `estado_operacion.dart` ofrece `EstadoOperacion` para mensajes breves y carga, `NotificacionApp` para avisos de formulario, `PanelEstadoApp` para estados ilustrados e `IndicadorRequisito` para validación. El color acompaña al icono y al estado semántico. Las ilustraciones exportadas de Figma viven en `assets/estados/`. Los tres iconos de registro viven en `assets/autenticacion/`.
- `LogoTharpon`, en `lib/compartido/widgets/logo_tarpon.dart`, renderiza `assets/logos/logo_tarpon.png`. `VarianteLogo.original` conserva el azul del activo. `VarianteLogo.fondoOscuro` usa la máscara alfa original con `#F5F5F5`. `FormatoLogo.completo` muestra la marca TARPON MX y `FormatoLogo.compacto` recorta el símbolo del mismo PNG. Ambas variantes se crean al renderizar. El archivo fuente se conserva intacto.

```dart
const LogoTharpon(
  ancho: 104,
  alto: 48,
  alineacion: Alignment.centerLeft,
  variante: VarianteLogo.fondoOscuro,
  formato: FormatoLogo.compacto,
)
```

## Autenticación y movimiento

Acceso, registro, solicitud de recuperación y nueva contraseña usan el mismo marco adaptable, con un máximo de 390 puntos lógicos, desplazamiento con teclado y un solo logotipo en la cabecera. En registro y restablecimiento, los requisitos y la coincidencia se actualizan mientras se escribe. El botón de registro se habilita al completar el formulario válido. Los avisos de confirmación mantienen las respuestas genéricas del servicio de autenticación.

`MovimientoApp` concentra las duraciones y curvas. Flutter implementa aparición con opacidad y desplazamiento de 250 ms, transiciones de estados, estilo de interacción de botones de 120 ms, diálogo de 220 ms y ajustes temporales del menú existente de 280 ms. Los componentes propios muestran estados estáticos cuando el sistema solicita movimiento reducido. Figma describe nado de 2.8 s y confirmación de 800 ms. La biblioteca consultada no contiene fotogramas clave exportables para esos gestos. El splash, el nado de marca y las animaciones completas quedan para una fase posterior.

Referencias consultadas en Figma:

- [Acceso](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=1-2), [registro](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=1-188), [requisitos](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=21-66), [discrepancia](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=21-189), [confirmación de contraseña](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=21-230).
- [Recuperación](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=44-130), [aviso de correo](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=44-141) y [estados](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=53-135). El formulario de nueva contraseña reutiliza estos patrones y los campos de registro.
- [Menú](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=5-94), [biblioteca de movimiento](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=50-190) e [identidad de administración](https://www.figma.com/design/wAdU0cD48cLYYkIdhU04nQ?node-id=1-2).

## Validación

`flutter pub get` resolvió los recursos. `flutter analyze` terminó sin incidencias. `flutter test` pasó 19 pruebas, incluidas las 15 existentes. La cobertura incluye el PNG decodificado, las variantes, el tema, el movimiento reducido, validación dinámica y una ventana de 320 × 560 con teclado simulado. Para revisar Android, ejecuta la app con el comando de la raíz y comprueba el contraste de la barra del sistema, los formularios al girar el dispositivo y la navegación mediante teclado.

## Fase 2 · Bienvenida, Inicio y navegación

La página oficial contiene Inicio, encabezado, menú y diálogo de cierre, y carece de un fotograma independiente de Bienvenida. Flutter muestra el logotipo claro centrado durante la inicialización real y entrega el resultado al mismo `ControlAcceso`. Android usa el fondo `#2A2A2A` antes del primer fotograma. El widget de Bienvenida es el punto de integración para el futuro splash animado.

Inicio usa las tarjetas del diseño para Clima, Mareas, Equipo y Mapa. Clima conserva Open-Meteo y permite actualizar deslizando hacia abajo. Mareas todavía carece de una fuente conectada. Equipo y Promociones conservan el acceso a su sección, cuyo catálogo sigue pendiente. El mapa de Inicio es una **Vista de ejemplo**, con los marcadores de Figma, y Consejos aún usa datos de ejemplo. Las categorías de equipo llevan a Equipo y quedan preparadas para los filtros cuando el catálogo esté disponible.

`EncabezadoNavegacion` concentra menú, identidad y perfil. El panel lateral se abre sobre el módulo actual, conserva una lista desplazable y aplica la selección dentro del mismo `IndexedStack`. Se puede cerrar con su botón, Atrás o el área exterior. El menú y Perfil usan `confirmarCierreSesion` con el servicio ya existente. El flujo de autenticación descarta el navegador privado al cerrar sesión.

Flutter resolvió los recursos, el análisis terminó sin incidencias y las 23 pruebas pasaron. Las pruebas nuevas cubren Bienvenida, navegación y Atrás, cancelación y confirmación del cierre a 320 × 500 y el acceso a Promociones.

Referencias de Figma consultadas mediante MCP

- [Inicio](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=1-33) y [encabezado](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=3-3).
- [Menú lateral](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=5-94) y [confirmación de cierre](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=38-136).
- [Movimiento](https://www.figma.com/design/LGkZ9KTPUBlnEzdci29niD?node-id=50-190). El panel usa el deslizamiento de 280 ms y lo omite con movimiento reducido. La revisión de los estados de carga de Android, el splash, los skeletons y las animaciones del sábalo quedan para la fase de pulido.
