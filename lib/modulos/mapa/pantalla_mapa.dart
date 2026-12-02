import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../compartido/servicios/repositorio_cliente.dart';
import '../../compartido/widgets/catalogo_cliente.dart';
import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/cristal_app.dart';
import '../../compartido/widgets/estado_operacion.dart';
import '../../compartido/widgets/panel_geografico.dart';
import '../../nucleo/colores_app.dart';

const _osm = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const _url = String.fromEnvironment(
  'MAP_TILE_URL',
  defaultValue: kReleaseMode ? '' : _osm,
);
const _atribucion = String.fromEnvironment('MAP_TILE_ATTRIBUTION');

class VistaPreviaMapa extends StatelessWidget {
  const VistaPreviaMapa({
    super.key,
    required this.centro,
    required this.puntos,
    required this.teselas,
  });

  final LatLng centro;
  final List<FilaCliente> puntos;
  final bool teselas;

  @override
  Widget build(BuildContext context) {
    final posiciones = puntos
        .where((fila) => fila['publicado'] == true)
        .map(coordenadaPunto)
        .whereType<LatLng>()
        .toSet();
    final proveedor =
        teselas &&
        _url.startsWith('https://') &&
        (_url == _osm || _atribucion.isNotEmpty);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 132,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: FlutterMap(
                    key: ValueKey((centro, Object.hashAll(posiciones))),
                    options: MapOptions(
                      initialCenter: posiciones.firstOrNull ?? centro,
                      initialZoom: 10,
                      initialCameraFit: posiciones.length < 2
                          ? null
                          : CameraFit.coordinates(
                              coordinates: posiciones.toList(),
                              padding: const EdgeInsets.all(28),
                              maxZoom: 10,
                            ),
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.none,
                      ),
                      backgroundColor: const Color(0xff192c36),
                    ),
                    children: [
                      if (proveedor)
                        ColorFiltered(
                          colorFilter: const ColorFilter.mode(
                            Color(0x4320303b),
                            BlendMode.srcOver,
                          ),
                          child: TileLayer(
                            urlTemplate: _url,
                            userAgentPackageName: 'com.example.tharpom_mx',
                          ),
                        ),
                      MarkerLayer(
                        markers: [
                          for (final posicion in posiciones)
                            Marker(
                              point: posicion,
                              width: 24,
                              height: 24,
                              child: const Icon(
                                Icons.location_on,
                                size: 23,
                                color: Color(0xff8ce0e2),
                                shadows: [Shadow(blurRadius: 5)],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              start: 4,
              end: 4,
              bottom: 4,
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: DecoratedBox(
                  decoration: const BoxDecoration(color: Color(0xdd191919)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    child: Text(
                      !proveedor
                          ? 'Cartografía no disponible'
                          : _url == _osm
                          ? '© OpenStreetMap'
                          : _atribucion,
                      style: Theme.of(context).textTheme.labelSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

LatLng? coordenadaPunto(FilaCliente fila) {
  final latitud = fila['latitud'];
  final longitud = fila['longitud'];
  if (latitud is! num ||
      longitud is! num ||
      !latitud.isFinite ||
      !longitud.isFinite ||
      latitud.abs() > 90 ||
      longitud.abs() > 180) {
    return null;
  }
  return LatLng(latitud.toDouble(), longitud.toDouble());
}

List<String> especiesPunto(FilaCliente fila) => [
  for (final vinculo in fila['puntos_especies'] as List? ?? [])
    if (vinculo case {
      'especies': {'publicado': true, 'nombre': final String nombre},
    })
      nombre,
];

enum CategoriaMapa {
  ambiental('Interés ambiental', Icons.eco_outlined),
  pesca('Pesca autorizada', Icons.set_meal_outlined),
  referencia('Referencia geográfica', Icons.place_outlined);

  const CategoriaMapa(this.etiqueta, this.icono);
  final String etiqueta;
  final IconData icono;

  Color get color => switch (this) {
    ambiental => const Color(0xffa3e1d6),
    pesca => const Color(0xffffd38b),
    referencia => const Color(0xffb8caff),
  };
}

CategoriaMapa categoriaPunto(FilaCliente fila) {
  final nombre = dato(fila, 'nombre').trim().toLowerCase();
  final descripcion = dato(fila, 'descripcion');
  final lineas = descripcion
      .split(RegExp(r'\r?\n'))
      .map((linea) => linea.trim());
  if (lineas.contains('Categoría: Referencia geográfica')) {
    return CategoriaMapa.referencia;
  }
  if (nombre.startsWith('zona ambiental') ||
      lineas.contains('Categoría: Interés ambiental')) {
    return CategoriaMapa.ambiental;
  }
  if (lineas.contains('Categoría: Pesca autorizada')) {
    for (final linea in lineas.where((l) => l.startsWith('Autorización: '))) {
      final url = Uri.tryParse(linea.substring('Autorización: '.length));
      if (url != null &&
          url.scheme == 'https' &&
          (url.host == 'gob.mx' || url.host.endsWith('.gob.mx')) &&
          url.path.length > 1 &&
          url.userInfo.isEmpty) {
        return CategoriaMapa.pesca;
      }
    }
  }
  return CategoriaMapa.referencia;
}

String? validarPublicacionMapa(FilaCliente fila) {
  final descripcion = dato(fila, 'descripcion');
  final fuente = descripcion
      .split(RegExp(r'\r?\n'))
      .map((linea) => Uri.tryParse(linea.trim()))
      .any(
        (uri) =>
            uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty,
      );
  if (dato(fila, 'nombre').trim().isEmpty ||
      coordenadaPunto(fila) == null ||
      !fuente) {
    return 'Agrega nombre, coordenadas verificadas y una fuente HTTPS en una línea de la descripción.';
  }
  if (descripcion
          .split(RegExp(r'\r?\n'))
          .any((l) => l.trim() == 'Categoría: Pesca autorizada') &&
      categoriaPunto(fila) != CategoriaMapa.pesca) {
    return 'Para publicar como pesca autorizada, agrega Autorización: seguida del enlace oficial específico.';
  }
  return null;
}

List<List<FilaCliente>> agruparPuntos(Iterable<FilaCliente> filas, int zoom) {
  const crs = Epsg3857();
  final celdas = <(int, int), List<FilaCliente>>{};
  for (final fila in filas) {
    if (coordenadaPunto(fila) case final punto?) {
      final pixel = crs.latLngToOffset(punto, zoom.toDouble());
      final clave = ((pixel.dx / 54).floor(), (pixel.dy / 54).floor());
      (celdas[clave] ??= []).add(fila);
    }
  }
  return celdas.values.toList();
}

class PantallaMapa extends StatefulWidget {
  const PantallaMapa({
    super.key,
    required this.entorno,
    required this.puntos,
    this.repo,
    this.teselas = true,
    this.especieRelacionada,
    this.verEspecie,
  });
  final EntornoGeo entorno;
  final ValueNotifier<Future<List<FilaCliente>>> puntos;
  final RepositorioCliente? repo;
  final bool teselas;
  final FilaCliente? especieRelacionada;
  final ValueChanged<String>? verEspecie;

  @override
  State<PantallaMapa> createState() => _PantallaMapaState();
}

class _PantallaMapaState extends State<PantallaMapa> {
  final _mapa = MapController();
  String _busqueda = '';
  LatLng? _gps;
  bool _localizando = false;
  bool _mapaListo = false;
  bool _falloMapa = false;
  int _versionMapa = 0;
  int _zoom = 11;
  CategoriaMapa? _categoria;
  Future<List<FilaCliente>>? _ajustado;
  static const _centro = LatLng(18.64592, -91.82991);

  @override
  void dispose() {
    _mapa.dispose();
    super.dispose();
  }

  void _centrar(LatLng destino, double zoom) {
    if (_mapaListo) _mapa.move(destino, zoom);
  }

  Future<void> _usarUbicacion() async {
    setState(() => _localizando = true);
    try {
      final sitio = await widget.entorno.localidad.localizar();
      if (!mounted) return;
      final punto = LatLng(sitio.latitud, sitio.longitud);
      setState(() => _gps = punto);
      _centrar(punto, 12);
    } catch (error) {
      if (mounted) {
        avisoCliente(
          context,
          error is FormatException
              ? error.message
              : 'No se pudo obtener la ubicación.',
        );
      }
    } finally {
      if (mounted) setState(() => _localizando = false);
    }
  }

  void _detalle(FilaCliente fila) {
    final foto = fila['imagen_path'] as String?;
    final especies = especiesPunto(fila);
    final bloques = dato(fila, 'descripcion')
        .split(RegExp(r'\r?\n\s*\r?\n'))
        .map((texto) => texto.trim())
        .where((texto) => texto.isNotEmpty && !texto.startsWith('Categoría:'))
        .toList();
    final fuentes = bloques.where((texto) => texto.startsWith('Fuentes ·'));
    final contenido = bloques
        .where((texto) => !texto.startsWith('Fuentes ·'))
        .toList();
    bool aviso(String texto) => RegExp(
      r'^(acceso|restricciones|ficha informativa|el puente|condiciones|pendiente)',
      caseSensitive: false,
    ).hasMatch(texto);
    DetalleCliente(
      titulo: dato(fila, 'nombre'),
      icono: categoriaPunto(fila).icono,
      fotos: [
        if (foto != null && foto.isNotEmpty && widget.repo != null)
          FotoCliente(repo: widget.repo!, ruta: foto),
      ],
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Chip(label: Text(categoriaPunto(fila).etiqueta)),
        ),
        if (contenido.isNotEmpty)
          TarjetaApp(child: TextoResumen(contenido.first)),
        for (final bloque in contenido.skip(1).where(aviso))
          TarjetaApp(child: SelectableText(bloque)),
        if (contenido.skip(1).any((texto) => !aviso(texto)))
          ApartadoCliente(
            titulo: 'Entorno y detalles',
            children: [
              for (final bloque
                  in contenido.skip(1).where((texto) => !aviso(texto)))
                for (final linea in bloque.split('\n'))
                  referenciaCliente(linea),
            ],
          ),
        if (fuentes.isNotEmpty)
          ApartadoCliente(
            titulo: 'Fuentes consultadas',
            children: [
              for (final bloque in fuentes)
                for (final linea in bloque.split('\n'))
                  referenciaCliente(linea),
            ],
          ),
        const EncabezadoApp(titulo: 'Especies asociadas'),
        if (especies.isEmpty) const Text('Sin especies publicadas asociadas.'),
        for (final vinculo in fila['puntos_especies'] as List? ?? [])
          if (vinculo case {
            'especies': {
              'publicado': true,
              'nombre': final String nombre,
              'id': final String id,
            },
          })
            FichaCliente(
              titulo: nombre,
              alAbrir: widget.verEspecie == null
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      widget.verEspecie!(id);
                    },
            )
          else if (vinculo case {
            'especies': {'publicado': true, 'nombre': final String nombre},
          })
            FichaCliente(titulo: nombre),
      ],
    ).abrirPanel(context);
  }

  Future<void> _actualizar() async {
    if (widget.repo == null) return;
    final consulta = widget.repo!.puntosPesca();
    widget.puntos.value = consulta;
    await consulta.then<void>((_) {}, onError: (Object _, StackTrace _) {});
  }

  void _zoomRelativo(int pasos) {
    if (!_mapaListo) return;
    final camara = _mapa.camera;
    _centrar(camara.center, (camara.zoom + pasos).clamp(2, 18).toDouble());
  }

  void _abrirGrupo(List<FilaCliente> grupo, LatLng centro) {
    if (_zoom < 17) {
      _centrar(centro, (_zoom + 2).clamp(2, 18).toDouble());
      return;
    }
    DetalleCliente(
      titulo: 'Lugares cercanos',
      icono: Icons.layers_outlined,
      children: [for (final fila in grupo) _fichaLugar(fila, desdeGrupo: true)],
    ).abrirPanel(context);
  }

  Widget _fichaLugar(FilaCliente fila, {bool desdeGrupo = false}) {
    final ruta = dato(fila, 'imagen_path');
    final repo = widget.repo;
    return FichaCliente(
      titulo: dato(fila, 'nombre'),
      subtitulo: categoriaPunto(fila).etiqueta,
      icono: categoriaPunto(fila).icono,
      foto: ruta.isEmpty || repo == null
          ? null
          : FotoCliente(repo: repo, ruta: ruta),
      alAbrir: () {
        if (desdeGrupo) Navigator.of(context).pop();
        if (!desdeGrupo) _centrar(coordenadaPunto(fila)!, 13);
        _detalle(fila);
      },
    );
  }

  Marker _marcador(List<FilaCliente> grupo) {
    final fila = grupo.first;
    final posicion = coordenadaPunto(fila)!;
    final conjunto = grupo.length > 1;
    final punto = conjunto
        ? LatLng(
            grupo.fold<double>(
                  0,
                  (suma, f) => suma + coordenadaPunto(f)!.latitude,
                ) /
                grupo.length,
            grupo.fold<double>(
                  0,
                  (suma, f) => suma + coordenadaPunto(f)!.longitude,
                ) /
                grupo.length,
          )
        : posicion;
    final categoria = categoriaPunto(fila);
    return Marker(
      point: punto,
      width: 48,
      height: 48,
      child: IconButton(
        key: ValueKey(conjunto ? 'grupo_${fila['id']}' : 'punto_${fila['id']}'),
        tooltip: conjunto
            ? '${grupo.length} lugares cercanos'
            : dato(fila, 'nombre'),
        onPressed: () => conjunto ? _abrirGrupo(grupo, punto) : _detalle(fila),
        style: IconButton.styleFrom(
          foregroundColor: ColoresApp.tarjeta,
          backgroundColor: conjunto ? ColoresApp.accion : categoria.color,
        ),
        icon: conjunto
            ? Text(
                '${grupo.length}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              )
            : Icon(categoria.icono),
      ),
    );
  }

  Widget _atribuciones(bool hayTeselas) {
    const urlCredito = String.fromEnvironment('MAP_TILE_ATTRIBUTION_URL');
    final uri = Uri.tryParse(urlCredito);
    final cred = uri?.scheme == 'https' && uri!.host.isNotEmpty ? uri : null;
    return Material(
      color: ColoresApp.tarjeta,
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (!hayTeselas)
            const Padding(
              padding: EdgeInsets.all(6),
              child: Text('Cartografía base no disponible'),
            )
          else ...[
            TextButton(
              onPressed: () =>
                  launchUrl(Uri.https('www.openstreetmap.org', '/copyright')),
              child: const Text('© OpenStreetMap contributors'),
            ),
            if (_url != _osm)
              if (cred == null)
                Text(_atribucion)
              else
                TextButton(
                  onPressed: () => launchUrl(cred),
                  child: const Text(_atribucion),
                ),
          ],
        ],
      ),
    );
  }

  Widget _panelLugares(
    List<FilaCliente> filas,
    AsyncSnapshot<List<FilaCliente>> estado,
  ) => DraggableScrollableSheet(
    initialChildSize: .27,
    minChildSize: .18,
    maxChildSize: .88,
    builder: (context, desplazamiento) => SuperficieCristal(
      flotante: true,
      difuminar: true,
      child: ListView(
        controller: desplazamiento,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
        children: [
          Center(
            child: Container(
              height: 4,
              width: 36,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outline,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: EncabezadoApp(titulo: 'Lugares · ${filas.length}'),
              ),
              IconButton(
                tooltip: 'Actualizar lugares',
                onPressed: widget.repo == null ? null : _actualizar,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          if (_falloMapa)
            TextButton(
              onPressed: () => setState(() {
                _versionMapa++;
                _falloMapa = false;
              }),
              child: const Text('Reintentar cartografía'),
            ),
          if (estado.hasError)
            const EstadoOperacion(
              tipo: TipoEstadoOperacion.error,
              mensaje: 'No se pudieron cargar los lugares.',
            )
          else if (estado.connectionState != ConnectionState.done &&
              !estado.hasData)
            const EstadoOperacion(
              tipo: TipoEstadoOperacion.carga,
              mensaje: 'Consultando lugares…',
            )
          else if (filas.isEmpty)
            Text(
              _busqueda.trim().isEmpty && _categoria == null
                  ? 'Aún no hay lugares publicados.'
                  : 'No hay coincidencias para este filtro.',
            ),
          for (final fila in filas)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _fichaLugar(fila),
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.puntos,
    builder: (context, futuro, _) => FutureBuilder(
      future: futuro,
      builder: (context, estado) {
        final especie = widget.especieRelacionada;
        final filas = (estado.data ?? [])
            .where(
              (fila) =>
                  fila['publicado'] == true &&
                  coordenadaPunto(fila) != null &&
                  (_categoria == null || categoriaPunto(fila) == _categoria) &&
                  (especie == null ||
                      (fila['puntos_especies'] as List? ?? []).any(
                        (v) =>
                            v is Map &&
                            v['especies'] is Map &&
                            v['especies']['publicado'] == true &&
                            v['especies']['id'] == especie['id'],
                      )) &&
                  coincideBusqueda([
                    dato(fila, 'nombre'),
                    dato(fila, 'descripcion'),
                    ...especiesPunto(fila),
                  ], _busqueda),
            )
            .toList();
        if (estado.connectionState == ConnectionState.done &&
            filas.isNotEmpty &&
            !identical(_ajustado, futuro)) {
          _ajustado = futuro;
          final posiciones = filas
              .map((fila) => coordenadaPunto(fila)!)
              .toList();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_mapaListo || _gps != null) return;
            if (posiciones.length == 1) {
              _centrar(posiciones.single, 11);
            } else {
              _mapa.fitCamera(
                CameraFit.coordinates(
                  coordinates: posiciones,
                  padding: const EdgeInsets.fromLTRB(24, 120, 68, 110),
                  maxZoom: 12,
                ),
              );
            }
          });
        }
        final proveedor =
            widget.teselas &&
            _url.startsWith('https://') &&
            ['{x}', '{y}', '{z}'].every(_url.contains) &&
            (_url == _osm || _atribucion.isNotEmpty);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FlutterMap(
                    mapController: _mapa,
                    options: MapOptions(
                      initialCenter: _centro,
                      initialZoom: 11,
                      minZoom: 2,
                      maxZoom: 18,
                      backgroundColor: const Color(0xff15232b),
                      onMapReady: () => _mapaListo = true,
                      onPositionChanged: (camara, _) {
                        final zoom = camara.zoom.floor();
                        if (_zoom != zoom) setState(() => _zoom = zoom);
                      },
                    ),
                    children: [
                      if (proveedor)
                        ColorFiltered(
                          colorFilter: _url == _osm
                              ? const ColorFilter.mode(
                                  Color(0x70405766),
                                  BlendMode.multiply,
                                )
                              : const ColorFilter.mode(
                                  Colors.transparent,
                                  BlendMode.srcOver,
                                ),
                          child: TileLayer(
                            key: ValueKey(_versionMapa),
                            urlTemplate: _url,
                            userAgentPackageName: 'com.example.tharpom_mx',
                            errorTileCallback: (_, _, _) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted && !_falloMapa) {
                                  setState(() => _falloMapa = true);
                                }
                              });
                            },
                          ),
                        ),
                      MarkerLayer(
                        markers: [
                          for (final grupo in agruparPuntos(filas, _zoom))
                            _marcador(grupo),
                          if (_gps case final posicion?)
                            Marker(
                              point: posicion,
                              child: const Tooltip(
                                message: 'Tu ubicación aproximada',
                                child: Icon(Icons.my_location),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 12),
                      child: SuperficieCristal(
                        flotante: true,
                        difuminar: true,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Acercar',
                              onPressed: () => _zoomRelativo(1),
                              icon: const Icon(Icons.add),
                            ),
                            IconButton(
                              tooltip: 'Alejar',
                              onPressed: () => _zoomRelativo(-1),
                              icon: const Icon(Icons.remove),
                            ),
                            IconButton(
                              tooltip: 'Centrar mapa',
                              onPressed: () => _centrar(_gps ?? _centro, 11),
                              icon: const Icon(Icons.center_focus_strong),
                            ),
                            IconButton(
                              tooltip: 'Usar mi ubicación',
                              onPressed: _localizando ? null : _usarUbicacion,
                              icon: const Icon(Icons.my_location),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _panelLugares(filas, estado),
                  PositionedDirectional(
                    start: 12,
                    end: 12,
                    top: 10,
                    child: SuperficieCristal(
                      flotante: true,
                      difuminar: true,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              onChanged: (texto) =>
                                  setState(() => _busqueda = texto),
                              decoration: InputDecoration(
                                labelText: especie == null
                                    ? 'Buscar lugares'
                                    : 'Buscar zonas de ${dato(especie, 'nombre')}',
                                prefixIcon: const Icon(Icons.search),
                              ),
                            ),
                            DropdownButtonHideUnderline(
                              child: DropdownButton<CategoriaMapa>(
                                isExpanded: true,
                                value: _categoria,
                                hint: const Text('Todas las categorías'),
                                items: [
                                  const DropdownMenuItem(
                                    child: Text('Todas las categorías'),
                                  ),
                                  for (final categoria in CategoriaMapa.values)
                                    DropdownMenuItem(
                                      value: categoria,
                                      child: Row(
                                        spacing: 8,
                                        children: [
                                          Icon(
                                            categoria.icono,
                                            color: categoria.color,
                                          ),
                                          Expanded(
                                            child: Text(categoria.etiqueta),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                                onChanged: (categoria) =>
                                    setState(() => _categoria = categoria),
                              ),
                            ),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: TextButton.icon(
                                icon: const Icon(Icons.info_outline, size: 18),
                                label: const Text('Leyenda'),
                                onPressed: () => showModalBottomSheet<void>(
                                  context: context,
                                  backgroundColor: Colors.transparent,
                                  builder: (context) => SafeArea(
                                    child: SuperficieCristal(
                                      flotante: true,
                                      difuminar: true,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          for (final categoria
                                              in CategoriaMapa.values)
                                            ListTile(
                                              leading: Icon(
                                                categoria.icono,
                                                color: categoria.color,
                                              ),
                                              title: Text(categoria.etiqueta),
                                              subtitle: Text(
                                                switch (categoria) {
                                                  CategoriaMapa.ambiental => 'Hábitat o interés ecológico documentado.',
                                                  CategoriaMapa.referencia => 'Ubicación documentada para consulta.',
                                                  CategoriaMapa.pesca => 'Sujeta a las condiciones del permiso oficial.',
                                                },
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _atribuciones(proveedor),
          ],
        );
      },
    ),
  );
}
