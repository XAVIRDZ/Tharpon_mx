import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../nucleo/modulo_app.dart';
import '../modelos/relacion_guia.dart';
import '../servicios/repositorio_cliente.dart';
import 'contenido_cliente.dart';
import 'controles_app.dart';
import 'cristal_app.dart';
import 'estado_operacion.dart';
import 'movimiento_cristal.dart';
import 'portada_modulo.dart';

enum TipoCatalogo { especies, consejos, equipo }

String precioMx(Object? cantidad) =>
    'MXN ${(cantidad as num).toStringAsFixed(2)}';

class DetalleCliente extends StatelessWidget {
  const DetalleCliente({
    super.key,
    required this.titulo,
    required this.children,
    this.fotos = const [],
    this.icono = Icons.article_outlined,
  });
  final String titulo;
  final List<Widget> children, fotos;
  final IconData icono;

  Future<void> abrirPanel(BuildContext context) => mostrarDialogoCristal<void>(
    context,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 540,
          maxHeight: MediaQuery.sizeOf(context).height * .8,
        ),
        child: SuperficieCristal(
          flotante: true,
          difuminar: true,
          child: Column(
            children: [
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: BackButton(),
              ),
              Expanded(child: _contenido()),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) =>
      pantallaCliente(titulo, _contenido(context));

  Widget _contenido([BuildContext? context]) => ListaCliente(
    children: [
      PortadaModulo(titulo: titulo, icono: icono),
      if (fotos.isNotEmpty)
        SizedBox(
          height: 240,
          child: PageView(
            children: [
              for (var i = 0; i < fotos.length; i++)
                Semantics(
                  label: 'Fotografía ${i + 1} de ${fotos.length}',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _ampliable(context, i),
                  ),
                ),
            ],
          ),
        ),
      if (fotos.length > 1)
        Text('${fotos.length} fotos · Desliza para ver la galería'),
      ...children,
    ],
  );

  Widget _ampliable(BuildContext? context, int indice) {
    final foto = fotos[indice];
    final tag = (this, indice);
    Widget imagen() =>
        context == null || MediaQuery.disableAnimationsOf(context)
        ? foto
        : Hero(tag: tag, child: foto);
    return Builder(
      builder: (contexto) => GestureDetector(
        onTap: () => abrirCliente<void>(
          contexto,
          pantallaCliente(
            titulo,
            Center(child: InteractiveViewer(child: imagen())),
          ),
        ),
        child: Semantics(
          button: true,
          label: 'Ampliar fotografía',
          child: imagen(),
        ),
      ),
    );
  }
}

class CatalogoCliente extends StatefulWidget {
  const CatalogoCliente({
    super.key,
    required this.repo,
    required this.tipo,
    this.cabecera = const [],
    this.abrirProducto,
    this.revision = 0,
    this.actualizarCabecera,
    this.abrirRelacionado,
    this.especieRelacionada,
    this.especieId,
  });
  final RepositorioCliente repo;
  final int revision;
  final Future<void> Function()? actualizarCabecera;
  final TipoCatalogo tipo;
  final List<Widget> cabecera;
  final void Function(FilaCliente)? abrirProducto;
  final void Function(ModuloApp, FilaCliente)? abrirRelacionado;
  final FilaCliente? especieRelacionada;
  final String? especieId;

  @override
  State<CatalogoCliente> createState() => _CatalogoClienteState();
}

class _CatalogoClienteState extends State<CatalogoCliente> {
  String _busqueda = '';
  String? _categoria;
  bool _soloFavoritos = false;
  bool _guardando = false;
  int _revisionFavoritos = 0;
  final _favoritos = ValueNotifier<Set<String>>({});

  bool get _especies => widget.tipo == TipoCatalogo.especies;
  bool get _consejos => widget.tipo == TipoCatalogo.consejos;

  @override
  void dispose() {
    _favoritos.dispose();
    super.dispose();
  }

  Future<(List<FilaCliente>, List<FilaCliente>)> _cargar() async {
    final repo = widget.repo;
    if (_especies) {
      final filas = await repo.especies();
      final id = widget.especieId;
      return (
        id == null ? filas : filas.where((fila) => fila['id'] == id).toList(),
        <FilaCliente>[],
      );
    }
    final revision = ++_revisionFavoritos;
    final resultado = await Future.wait([
      _consejos ? repo.consejos() : repo.productos(),
      repo.categorias(equipo: !_consejos),
      if (_consejos) repo.favoritos(),
    ]);
    if (_consejos && mounted && revision == _revisionFavoritos && !_guardando) {
      _favoritos.value = resultado[2] as Set<String>;
    }
    final filas = resultado[0] as List<FilaCliente>;
    final categorias = resultado[1] as List<FilaCliente>;
    final especie = widget.especieRelacionada;
    if (especie == null) return (filas, categorias);
    final tipo = _consejos ? RelacionGuia.consejos : RelacionGuia.equipo;
    final ids = await repo.idsRelacionGuia(especie['id'] as String, tipo);
    final referencias = ids == null
        ? referenciasEditoriales(dato(especie, 'recomendaciones'), tipo)
        : const <String>{};
    bool coincide(FilaCliente fila, String nombre) =>
        ids?.contains(fila['id']) ??
        referencias.contains(dato(fila, nombre).trim().toLowerCase());
    if (_consejos) {
      final relacionados = filas
          .where((fila) => coincide(fila, 'titulo'))
          .toList();
      final categoriasUsadas = relacionados
          .map((fila) => fila['categoria_id'])
          .toSet();
      return (
        relacionados,
        categorias
            .where((fila) => categoriasUsadas.contains(fila['id']))
            .toList(),
      );
    }
    final relacionadas = categorias
        .where((fila) => coincide(fila, 'nombre'))
        .toList();
    final categoriasIds = relacionadas.map((fila) => fila['id']).toSet();
    return (
      filas
          .where((fila) => categoriasIds.contains(fila['categoria_id']))
          .toList(),
      relacionadas,
    );
  }

  Future<void> _alternar(BuildContext contexto, String id) async {
    if (_guardando) return;
    _guardando = true;
    _revisionFavoritos++;
    final guardados = _favoritos.value;
    final quitar = guardados.contains(id);
    try {
      await widget.repo.favorito(id, !quitar);
      if (mounted) {
        final actualizados = {...guardados};
        if (quitar) {
          actualizados.remove(id);
        } else {
          actualizados.add(id);
        }
        _favoritos.value = actualizados;
      }
    } catch (_) {
      if (contexto.mounted) {
        avisoCliente(contexto, 'No se pudo actualizar el favorito.');
      }
    } finally {
      _guardando = false;
    }
  }

  Widget _botonFavorito(String id) => ValueListenableBuilder(
    valueListenable: _favoritos,
    builder: (context, guardados, _) {
      final guardado = guardados.contains(id);
      return IconButton(
        tooltip: guardado ? 'Quitar favorito' : 'Guardar favorito',
        isSelected: guardado,
        onPressed: () => _alternar(context, id),
        icon: const Icon(Icons.bookmark_border),
        selectedIcon: const Icon(Icons.bookmark),
      );
    },
  );

  String _titulo(FilaCliente fila) =>
      dato(fila, _consejos ? 'titulo' : 'nombre');

  Widget? _foto(FilaCliente fila) {
    final ruta = _especies || _consejos
        ? fila['imagen_path'] as String?
        : rutasProducto(fila).firstOrNull;
    return ruta == null || ruta.isEmpty
        ? null
        : FotoCliente(repo: widget.repo, ruta: ruta);
  }

  void _detalle(FilaCliente fila) {
    if (widget.abrirProducto case final abrir?) {
      abrir(fila);
      return;
    }
    final foto = _foto(fila);
    final detalle = DetalleCliente(
      titulo: _titulo(fila),
      icono: _consejos ? Icons.menu_book_outlined : Icons.set_meal_outlined,
      fotos: [?foto],
      children: [
        if (_consejos) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: _botonFavorito(fila['id'] as String),
          ),
          if (dato(fila, 'resumen').isNotEmpty)
            TarjetaApp(child: TextoResumen(dato(fila, 'resumen'))),
          _articulo(dato(fila, 'contenido')),
        ] else if (_especies)
          ..._fichaEspecie(fila),
      ],
    );
    if (_consejos || _especies) {
      detalle.abrirPanel(context);
    } else {
      abrirCliente<void>(context, detalle);
    }
  }

  List<String> _parrafos(String texto) => texto
      .replaceAll('\r\n', '\n')
      .split(RegExp(r'\n\s*\n'))
      .map((texto) => texto.trim())
      .where((texto) => texto.isNotEmpty)
      .toList();

  bool _esFuente(String texto) => texto.startsWith('Fuentes · consulta ');

  Widget _articulo(String texto) {
    final parrafos = _parrafos(texto);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _seccion(
          'Leer artículo completo',
          parrafos.where((texto) => !_esFuente(texto)),
        ),
        if (parrafos.any(_esFuente)) _fuentes(parrafos.where(_esFuente)),
      ],
    );
  }

  Iterable<Widget> _fichaEspecie(FilaCliente fila) sync* {
    final informacion = _parrafos(dato(fila, 'descripcion'));
    final habitat = _parrafos(dato(fila, 'habitat'));
    final recomendaciones = _parrafos(dato(fila, 'recomendaciones'));
    final tecnico = 'Técnicas por especie';
    String seccion(String titulo) {
      final prefijo = '$titulo\n';
      return recomendaciones
              .where((texto) => texto.startsWith(prefijo))
              .firstOrNull
              ?.substring(prefijo.length) ??
          '';
    }

    Widget navegar(ModuloApp modulo, String titulo, IconData icono) =>
        FichaCliente(
          titulo: titulo,
          icono: icono,
          alAbrir: () {
            Navigator.of(context).pop();
            widget.abrirRelacionado!(modulo, fila);
          },
        );

    if (dato(fila, 'nombre_cientifico').isNotEmpty) {
      yield Align(
        alignment: AlignmentDirectional.centerStart,
        child: Chip(
          label: Text(
            dato(fila, 'nombre_cientifico'),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        ),
      );
    }
    final descripcion = informacion
        .where((texto) => !_esFuente(texto))
        .toList();
    if (descripcion.isNotEmpty) {
      yield TarjetaApp(child: TextoResumen(descripcion.first));
    }
    if (descripcion.length > 1) {
      yield _seccion('Identificación y características', descripcion.skip(1));
    }
    final equipo = seccion('Equipo educativo');
    final fichasEquipo = <Widget>[];
    if (equipo.isEmpty) {
      fichasEquipo.add(
        const TarjetaApp(
          child: Text('La recomendación educativa está pendiente.'),
        ),
      );
    } else {
      for (final texto
          in equipo.split('\n').where((texto) => texto.trim().isNotEmpty)) {
        final corte = texto.indexOf(':');
        final categoria = corte < 0
            ? 'Equipo'
            : texto.substring(0, corte).trim();
        final detalle = corte < 0 ? texto : texto.substring(corte + 1).trim();
        fichasEquipo.add(
          FichaCliente(
            titulo: categoria,
            subtitulo: detalle,
            icono: switch (categoria.toLowerCase()) {
              'caña' => Icons.linear_scale_outlined,
              'carrete' => Icons.rotate_right_rounded,
              'línea' => Icons.timeline_outlined,
              'líder' => Icons.link_rounded,
              'señuelos' => Icons.set_meal_outlined,
              _ => Icons.handyman_outlined,
            },
          ),
        );
      }
    }
    yield ApartadoCliente(titulo: 'Equipo recomendado', children: fichasEquipo);
    yield _seccion('Técnicas y consejos', [
      seccion(tecnico),
      if (seccion(tecnico).isEmpty &&
          seccion('Consejos relacionados').isNotEmpty)
        seccion('Consejos relacionados'),
    ]);
    if (widget.abrirRelacionado != null) {
      yield navegar(
        ModuloApp.consejos,
        'Ver consejos',
        Icons.menu_book_outlined,
      );
    }
    yield _seccion(
      'Hábitat y distribución geográfica',
      habitat.where((texto) => !_esFuente(texto)),
    );
    if (widget.abrirRelacionado != null) {
      yield navegar(ModuloApp.mapa, 'Ver zonas en el mapa', Icons.map_outlined);
    }
    yield _seccion('Conservación', [seccion('Conservación')]);
    yield _seccion('Normativa', [seccion('Normativa')]);
    final fuentes = [
      ...informacion,
      ...habitat,
      ...recomendaciones,
    ].where(_esFuente);
    if (fuentes.isNotEmpty) yield _fuentes(fuentes);
  }

  Widget _seccion(String titulo, Iterable<String> parrafos) => ApartadoCliente(
    titulo: titulo,
    children: [
      for (final texto in parrafos.where((texto) => texto.isNotEmpty))
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SelectableText(texto),
        ),
    ],
  );

  Widget _fuentes(Iterable<String> fuentes) => ApartadoCliente(
    titulo: 'Fuentes consultadas',
    children: [
      for (final grupo in fuentes)
        for (final entrada in grupo.split('\n'))
          if (entrada.trim().isNotEmpty) referenciaCliente(entrada),
    ],
  );

  @override
  Widget build(BuildContext context) => ConsultaCliente(
    cargar: _cargar,
    revision: widget.revision,
    cabecera: widget.cabecera.isEmpty
        ? null
        : Column(children: widget.cabecera),
    builder:
        (
          context,
          (List<FilaCliente>, List<FilaCliente>) datos,
          recargar,
        ) => ValueListenableBuilder(
          valueListenable: _favoritos,
          builder: (context, guardados, _) {
            final categoria = datos.$2.any((fila) => fila['id'] == _categoria)
                ? _categoria
                : null;
            Future<void> actualizar() => Future.wait<void>([
              recargar(),
              if (widget.actualizarCabecera case final recargar?) recargar(),
            ]);
            final visibles = datos.$1.where(
              (fila) =>
                  (!_soloFavoritos || guardados.contains(fila['id'])) &&
                  (categoria == null || fila['categoria_id'] == categoria) &&
                  coincideBusqueda([
                    _titulo(fila),
                    dato(fila, 'nombre_cientifico'),
                    dato(fila, 'marca'),
                    dato(fila, 'modelo'),
                    dato(fila, 'resumen'),
                  ], _busqueda),
            );
            return ListaCliente(
              actualizar: actualizar,
              children: [
                PortadaModulo(
                  descripcion: widget.especieRelacionada == null
                      ? null
                      : 'Relacionado con ${dato(widget.especieRelacionada!, 'nombre')}',
                  icono: switch (widget.tipo) {
                    TipoCatalogo.especies => Icons.set_meal_outlined,
                    TipoCatalogo.consejos => Icons.menu_book_outlined,
                    TipoCatalogo.equipo => Icons.inventory_2_outlined,
                  },
                  titulo: switch (widget.tipo) {
                    TipoCatalogo.especies => 'Especies de peces',
                    TipoCatalogo.consejos => 'Consejos',
                    TipoCatalogo.equipo => 'Equipo de la tienda',
                  },
                  foto: widget.tipo == TipoCatalogo.equipo
                      ? 'assets/inicio/canas-carretes.jpg'
                      : null,
                ),
                ...widget.cabecera,
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (s) => setState(() => _busqueda = s),
                        decoration: const InputDecoration(
                          labelText: 'Buscar',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Actualizar',
                      onPressed: actualizar,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                if (_consejos)
                  FilterChip(
                    label: const Text('Mis favoritos'),
                    selected: _soloFavoritos,
                    onSelected: (v) => setState(() {
                      _soloFavoritos = v;
                      if (v) _categoria = null;
                    }),
                  ),
                if (_consejos && datos.$2.isNotEmpty)
                  const EncabezadoApp(titulo: 'Explorar por categoría'),
                if (_consejos && datos.$2.isNotEmpty)
                  LayoutBuilder(
                    builder: (context, limites) {
                      final ancho = limites.maxWidth < 265
                          ? limites.maxWidth
                          : (limites.maxWidth - 10) / 2;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final categoria in datos.$2)
                            SizedBox(
                              width: ancho,
                              child: Semantics(
                                selected: _categoria == categoria['id'],
                                child: Card(
                                  margin: EdgeInsets.zero,
                                  color: _categoria == categoria['id']
                                      ? Theme.of(context)
                                            .colorScheme
                                            .surfaceContainerHigh
                                      : null,
                                  child: InkWell(
                                    onTap: () => setState(() {
                                      _categoria = _categoria == categoria['id']
                                          ? null
                                          : categoria['id'] as String;
                                    }),
                                    borderRadius: BorderRadius.circular(14),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        children: [
                                          ?_iconoCategoria(
                                            dato(categoria, 'nombre'),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              dato(categoria, 'nombre'),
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
                      );
                    },
                  )
                else if (datos.$2.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Todas'),
                        selected: _categoria == null,
                        onSelected: (_) => setState(() => _categoria = null),
                      ),
                      for (final categoria in datos.$2)
                        ChoiceChip(
                          label: Text(dato(categoria, 'nombre')),
                          selected: _categoria == categoria['id'],
                          onSelected: (v) => setState(
                            () => _categoria = v
                                ? categoria['id'] as String
                                : null,
                          ),
                        ),
                    ],
                  ),
                if (visibles.isEmpty)
                  PanelEstadoApp(
                    tipo: TipoEstadoOperacion.vacio,
                    mensaje: _soloFavoritos
                        ? 'No hay consejos favoritos que mostrar.'
                        : (datos.$1.isEmpty
                              ? 'No hay contenido publicado.'
                              : 'No hay coincidencias.'),
                  ),
                if (!_consejos && visibles.isNotEmpty)
                  LayoutBuilder(
                    builder: (context, limites) {
                      final escala = MediaQuery.textScalerOf(context);
                      final columnas = limites.maxWidth >= escala.scale(310)
                          ? 2
                          : 1;
                      const espacio = 12.0;
                      final ancho =
                          (limites.maxWidth - (columnas - 1) * espacio) /
                          columnas;
                      return Wrap(
                        spacing: espacio,
                        runSpacing: espacio,
                        children: [
                          for (final fila in visibles)
                            SizedBox(
                              width: ancho,
                              child: TarjetaVisualCliente(
                                key: ValueKey(fila['id']),
                                titulo: _titulo(fila),
                                icono: _especies
                                    ? Icons.set_meal_outlined
                                    : Icons.inventory_2_outlined,
                                foto: _foto(fila),
                                subtitulo: _especies
                                    ? dato(fila, 'nombre_cientifico')
                                    : "${precioMx(fila['precio'])} · ${disponibilidad(fila)}",
                                alAbrir: () => _detalle(fila),
                              ),
                            ),
                        ],
                      );
                    },
                  )
                else
                  for (final fila in visibles)
                    FichaCliente(
                      titulo: _titulo(fila),
                      foto: _foto(fila),
                      icono: Icons.menu_book_outlined,
                      subtitulo: dato(fila, 'resumen'),
                      alAbrir: () => _detalle(fila),
                      accion: _botonFavorito(fila['id'] as String),
                    ),
              ],
            );
          },
        ),
  );
}

List<String> rutasProducto(FilaCliente producto) {
  final filas = List<FilaCliente>.from(
    producto['imagenes_productos'] as List? ?? [],
  );
  filas.sort((a, b) => (a['orden'] as int).compareTo(b['orden'] as int));
  return filas
      .map((fila) => dato(fila, 'ruta'))
      .where((ruta) => ruta.isNotEmpty)
      .toList();
}

String disponibilidad(FilaCliente producto) =>
    (producto['existencias'] as int) > 0 ? 'Disponible' : 'Agotado';

Widget? _iconoCategoria(String nombre) {
  final recurso = switch (nombre) {
    'Nudos' => 'nudos',
    'Técnicas' => 'tecnicas',
    'Equipo' => 'equipo',
    'Conservación' => 'conservacion',
    'Seguridad' => 'seguridad',
    _ => null,
  };
  return recurso == null
      ? null
      : SvgPicture.asset(
          'assets/consejos/$recurso.svg',
          width: 30,
          height: 30,
          excludeFromSemantics: true,
        );
}
