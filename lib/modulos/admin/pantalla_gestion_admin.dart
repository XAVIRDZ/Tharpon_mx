import 'dart:async';

import '../../compartido/servicios/limite_consulta.dart';

import 'package:flutter/material.dart';

import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/estado_operacion.dart';
import '../../compartido/widgets/portada_modulo.dart';
import '../../nucleo/medidas_app.dart';
import '../../nucleo/colores_app.dart';
import 'dialogo_admin.dart';
import 'editor_admin.dart';
import 'modulos_admin.dart';
import 'repositorio_admin.dart';
import 'relaciones_guia_admin.dart';
import 'vinculos_admin.dart';

enum _AccionRegistro { editar, fotos, especies, guia, eliminar }

enum _Publicacion {
  todos('Todos', null),
  publicados('Publicados', true),
  borradores('Borradores', false);

  const _Publicacion(this.texto, this.valor);
  final String texto;
  final bool? valor;
}

class PantallaGestionAdmin extends StatefulWidget {
  const PantallaGestionAdmin({
    super.key,
    required this.modulo,
    required this.repo,
  });

  final ModuloAdmin modulo;
  final RepositorioAdmin repo;

  @override
  State<PantallaGestionAdmin> createState() => _PantallaGestionAdminState();
}

class _PantallaGestionAdminState extends State<PantallaGestionAdmin> {
  _Publicacion _publicacion = _Publicacion.todos;
  EstadoReporte? _estado;
  Timer? _debounce;
  String _busqueda = '';
  int _pagina = 0;
  final _eliminando = <String>{};
  late Future<List<FilaAdmin>> _consulta = _consultar();

  Future<List<FilaAdmin>> _consultar() => consultaAcotada(
    () => widget.repo.listar(
      widget.modulo,
      pagina: _pagina,
      busqueda: _busqueda,
      publicado: _publicacion.valor,
      estado: _estado,
    ),
  );

  Future<void> _recargar() async {
    final nueva = _consultar();
    setState(() {
      _consulta = nueva;
    });
    // FutureBuilder presenta el error y permite reintentar.
    try {
      await nueva;
    } catch (_) {}
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _buscar(String valor) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      setState(() {
        _busqueda = valor.trim();
        _pagina = 0;
        _consulta = _consultar();
      });
    });
  }

  Future<void> _editar([FilaAdmin? fila]) async {
    final guardado = await abrirCliente<bool>(
      context,
      EditorAdmin(modulo: widget.modulo, repo: widget.repo, fila: fila),
    );
    if (guardado == true && mounted) {
      avisoCliente(context, 'Cambios guardados.', exito: true);
      await _recargar();
    }
  }

  Future<void> _eliminar(FilaAdmin fila) async {
    final id = fila['id'] as String;
    if (!_eliminando.add(id)) return;
    try {
      final confirmado = await confirmarAdmin(
        context,
        titulo: 'Eliminar ${textoRegistro(widget.modulo, fila)}',
        mensaje: widget.modulo.avisoEliminar,
        accion: 'Eliminar',
      );
      if (confirmado != true || !mounted) return;
      try {
        await widget.repo.eliminar(widget.modulo, id);
        if (!mounted) return;
        _pagina = 0;
        unawaited(_recargar());
        avisoCliente(context, 'Registro eliminado.');
      } catch (error) {
        if (mounted) avisoCliente(context, mensajeGestion(error));
      }
    } finally {
      _eliminando.remove(id);
    }
  }

  void _accion(_AccionRegistro accion, FilaAdmin fila) {
    switch (accion) {
      case _AccionRegistro.editar:
        unawaited(_editar(fila));
      case _AccionRegistro.eliminar:
        unawaited(_eliminar(fila));
      case _AccionRegistro.guia:
        abrirCliente<void>(
          context,
          RelacionesGuiaAdmin(repo: widget.repo, especie: fila),
        );
      case _AccionRegistro.fotos:
      case _AccionRegistro.especies:
        abrirCliente<void>(
          context,
          VinculosAdmin(
            repo: widget.repo,
            modulo: widget.modulo,
            fila: fila,
            asociarEspecies: accion == _AccionRegistro.especies,
          ),
        );
    }
  }

  Widget _tarjeta(FilaAdmin fila) {
    final modulo = widget.modulo;
    final modo = modulo.modo;
    final nombre = textoRegistro(modulo, fila);
    final (estado, simbolo, positivo) = switch (modo) {
      ModoGestion.catalogo =>
        fila['publicado'] == true
            ? ('Publicado', Icons.check_circle_outline, true)
            : ('Borrador', Icons.edit_note, false),
      ModoGestion.reportes => (
        EstadoReporte.etiquetaDe(fila['estado']),
        Icons.flag_outlined,
        fila['estado'] == EstadoReporte.resuelto.valor,
      ),
      ModoGestion.consulta =>
        fila['activo'] == true
            ? ('Activo', Icons.check_circle_outline, true)
            : ('Inactivo', Icons.remove_circle_outline, false),
    };
    final detalles = switch (modulo) {
      ModuloAdmin.productos => [
        dato(fila, 'marca'),
        dato(fila, 'modelo'),
        if (fila['precio'] case final num precio)
          'MXN ${precio.toStringAsFixed(2)}',
        if (fila['existencias'] != null) '${fila['existencias']} en existencia',
      ],
      ModuloAdmin.promociones => [
        if (fila['precio_oferta'] case final num precio)
          'MXN ${precio.toStringAsFixed(2)}',
        fechaLocal(dato(fila, 'fin')),
      ],
      ModuloAdmin.especies => [
        dato(fila, 'nombre_cientifico'),
        dato(fila, 'habitat'),
      ],
      ModuloAdmin.puntos => [dato(fila, 'latitud'), dato(fila, 'longitud')],
      ModuloAdmin.consejos => [dato(fila, 'resumen')],
      ModuloAdmin.usuarios => [
        fila['rol'] == 'admin' ? 'Administrador' : 'Cliente',
        fechaLocal(dato(fila, 'creado_en')),
      ],
      ModuloAdmin.reportes => [
        fechaLocal(dato(fila, 'creado_en')),
        dato(fila, 'descripcion'),
      ],
      ModuloAdmin.categorias || ModuloAdmin.categoriasConsejos => [
        dato(fila, 'descripcion'),
        if (fila['orden'] != null) "Orden ${fila['orden']}",
      ],
    }.where((valor) => valor.isNotEmpty).join(' · ');
    final distintivo = Chip(
      avatar: Icon(
        simbolo,
        size: 16,
        color: positivo ? ColoresApp.exito : null,
      ),
      label: Text(estado),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: MedidasApp.pequeno),
      child: TarjetaApp(
        relleno: const EdgeInsets.all(MedidasApp.medio),
        alPulsar: () {
          if (modo != ModoGestion.consulta) {
            _editar(fila);
            return;
          }
          abrirCliente<void>(
            context,
            pantallaCliente(
              'Usuario',
              ListaCliente(
                children: [
                  PortadaModulo(
                    titulo: nombre,
                    icono: modulo.icono,
                    descripcion: detalles,
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: distintivo,
                  ),
                ],
              ),
            ),
          );
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: MedidasApp.medio,
          children: [
            SelloModulo(icono: modulo.icono),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nombre, style: Theme.of(context).textTheme.titleMedium),
                  if (detalles.isNotEmpty)
                    Text(
                      detalles,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  distintivo,
                ],
              ),
            ),
            if (modulo.publicable)
              PopupMenuButton<_AccionRegistro>(
                tooltip: 'Acciones del registro',
                onSelected: (accion) => _accion(accion, fila),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: _AccionRegistro.editar,
                    child: Text('Editar'),
                  ),
                  if (modulo.admiteFotos)
                    const PopupMenuItem(
                      value: _AccionRegistro.fotos,
                      child: Text('Fotografías'),
                    ),
                  if (modulo == ModuloAdmin.puntos)
                    const PopupMenuItem(
                      value: _AccionRegistro.especies,
                      child: Text('Especies asociadas'),
                    ),
                  if (modulo == ModuloAdmin.especies)
                    const PopupMenuItem(
                      value: _AccionRegistro.guia,
                      child: Text('Consejos y equipo relacionados'),
                    ),
                  const PopupMenuItem(
                    value: _AccionRegistro.eliminar,
                    child: Text('Eliminar'),
                  ),
                ],
              ),
            if (!modulo.publicable) const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _recargar,
    child: ListView(
      key: PageStorageKey(widget.modulo),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(MedidasApp.margenPantalla),
      children: [
        PortadaModulo(
          titulo: widget.modulo.titulo,
          icono: widget.modulo.icono,
          descripcion: switch (widget.modulo) {
            ModuloAdmin.productos => 'Inventario, precios y fotografías',
            ModuloAdmin.categorias => 'Organización del catálogo de equipo',
            ModuloAdmin.promociones => 'Ofertas y vigencia',
            ModuloAdmin.especies => 'Fichas de peces y hábitats',
            ModuloAdmin.puntos => 'Ubicaciones y especies asociadas',
            ModuloAdmin.consejos => 'Guías y técnicas de pesca',
            ModuloAdmin.categoriasConsejos => 'Temas para organizar las guías',
            ModuloAdmin.reportes => 'Seguimiento y respuesta',
            ModuloAdmin.usuarios => 'Perfiles y estado de cuenta',
          },
          foto: switch (widget.modulo) {
            ModuloAdmin.productos => 'assets/inicio/canas-carretes.jpg',
            ModuloAdmin.promociones => 'assets/inicio/senuelos-accesorios.jpg',
            _ => null,
          },
          accion: widget.modulo.publicable
              ? BotonPrincipal(
                  texto: 'Nuevo registro',
                  icono: Icons.add,
                  alPulsar: _editar,
                )
              : null,
        ),
        const SizedBox(height: MedidasApp.normal),
        TarjetaApp(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: MedidasApp.medio,
            children: [
              Text(
                'Buscar y filtrar',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              TextField(
                onChanged: _buscar,
                decoration: const InputDecoration(
                  labelText: 'Buscar por nombre',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              if (widget.modulo.publicable)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final valor in _Publicacion.values)
                      ChoiceChip(
                        label: Text(valor.texto),
                        selected: _publicacion == valor,
                        onSelected: (_) => setState(() {
                          _publicacion = valor;
                          _pagina = 0;
                          _consulta = _consultar();
                        }),
                      ),
                  ],
                ),
              if (widget.modulo == ModuloAdmin.reportes)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final estado in [null, ...EstadoReporte.values])
                      ChoiceChip(
                        label: Text(estado?.etiqueta ?? 'Todos'),
                        selected: _estado == estado,
                        onSelected: (_) => setState(() {
                          _estado = estado;
                          _pagina = 0;
                          _consulta = _consultar();
                        }),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: MedidasApp.normal),
        FutureBuilder<List<FilaAdmin>>(
          future: _consulta,
          builder: (context, estado) {
            if (estado.connectionState != ConnectionState.done &&
                !estado.hasData) {
              return const CargaPez();
            }
            if (estado.hasError) {
              return PanelEstadoApp(
                tipo: TipoEstadoOperacion.error,
                mensaje: 'No se pudieron cargar los registros.',
                acciones: [
                  BotonSecundario(texto: 'Reintentar', alPulsar: _recargar),
                ],
              );
            }
            final filas = estado.data!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (filas.isEmpty)
                  const EstadoOperacion(
                    tipo: TipoEstadoOperacion.vacio,
                    mensaje: 'No se encontraron registros.',
                  ),
                for (final fila in filas.take(RepositorioAdmin.tamanoPagina))
                  _tarjeta(fila),
                if (_pagina > 0 || filas.length > RepositorioAdmin.tamanoPagina)
                  OverflowBar(
                    alignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: _pagina > 0
                            ? () {
                                _pagina--;
                                unawaited(_recargar());
                              }
                            : null,
                        child: const Text('Anterior'),
                      ),
                      Text('Página ${_pagina + 1}'),
                      TextButton(
                        onPressed: filas.length > RepositorioAdmin.tamanoPagina
                            ? () {
                                _pagina++;
                                unawaited(_recargar());
                              }
                            : null,
                        child: const Text('Siguiente'),
                      ),
                    ],
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}
