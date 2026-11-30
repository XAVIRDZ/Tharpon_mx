import 'dart:async';

import 'package:flutter/material.dart';

import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/estado_operacion.dart';
import '../../nucleo/medidas_app.dart';
import 'editor_admin.dart';
import 'modulos_admin.dart';
import 'repositorio_admin.dart';
import 'vinculos_admin.dart';

enum _AccionRegistro { editar, fotos, especies, eliminar }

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

  Future<List<FilaAdmin>> _consultar() => widget.repo.listar(
    widget.modulo,
    pagina: _pagina,
    busqueda: _busqueda,
    publicado: _publicacion.valor,
    estado: _estado,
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
      avisoCliente(context, 'Cambios guardados.');
      await _recargar();
    }
  }

  Future<void> _eliminar(FilaAdmin fila) async {
    final id = fila['id'] as String;
    if (!_eliminando.add(id)) return;
    try {
      final confirmado = await showDialog<bool>(
        context: context,
        useRootNavigator: false,
        builder: (context) => AlertDialog(
          title: Text('Eliminar ${textoRegistro(widget.modulo, fila)}'),
          content: Text(widget.modulo.avisoEliminar),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Eliminar'),
            ),
          ],
        ),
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
    final subtitulo = switch (modo) {
      ModoGestion.catalogo =>
        fila['publicado'] == true ? 'Publicado' : 'Borrador',
      ModoGestion.reportes => EstadoReporte.etiquetaDe(fila['estado']),
      ModoGestion.consulta =>
        '${fila['rol'] == 'admin' ? 'Administrador' : 'Cliente'} · ${fila['activo'] == true ? 'Activo' : 'Inactivo'}',
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(nombre),
        subtitle: Text(subtitulo),
        onTap: () {
          if (modo == ModoGestion.consulta) {
            abrirCliente<void>(
              context,
              pantallaCliente(
                'Usuario',
                ListaCliente(
                  children: [
                    EncabezadoApp(titulo: nombre, descripcion: subtitulo),
                    Text('Registro: ${fechaLocal(dato(fila, 'creado_en'))}'),
                  ],
                ),
              ),
            );
          } else {
            _editar(fila);
          }
        },
        trailing: modulo.publicable
            ? PopupMenuButton<_AccionRegistro>(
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
                  const PopupMenuItem(
                    value: _AccionRegistro.eliminar,
                    child: Text('Eliminar'),
                  ),
                ],
              )
            : const Icon(Icons.chevron_right),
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
        EncabezadoApp(titulo: widget.modulo.titulo),
        const SizedBox(height: 12),
        if (widget.modulo.publicable)
          BotonPrincipal(
            texto: 'Nuevo registro',
            icono: Icons.add,
            alPulsar: _editar,
          ),
        const SizedBox(height: 10),
        TextField(
          onChanged: _buscar,
          decoration: const InputDecoration(
            labelText: 'Buscar por nombre',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 10),
        if (widget.modulo.publicable)
          DropdownButtonFormField<_Publicacion>(
            initialValue: _publicacion,
            decoration: const InputDecoration(labelText: 'Publicación'),
            items: [
              for (final valor in _Publicacion.values)
                DropdownMenuItem(value: valor, child: Text(valor.texto)),
            ],
            onChanged: (valor) {
              if (valor == null) return;
              setState(() {
                _publicacion = valor;
                _pagina = 0;
                _consulta = _consultar();
              });
            },
          ),
        const SizedBox(height: 10),
        if (widget.modulo == ModuloAdmin.reportes)
          DropdownButtonFormField<EstadoReporte>(
            initialValue: _estado,
            decoration: const InputDecoration(labelText: 'Estado del reporte'),
            items: [
              const DropdownMenuItem(child: Text('Todos')),
              for (final estado in EstadoReporte.values)
                DropdownMenuItem(value: estado, child: Text(estado.etiqueta)),
            ],
            onChanged: (estado) {
              setState(() {
                _estado = estado;
                _pagina = 0;
                _consulta = _consultar();
              });
            },
          ),
        if (widget.modulo == ModuloAdmin.reportes) const SizedBox(height: 10),
        FutureBuilder<List<FilaAdmin>>(
          future: _consulta,
          builder: (context, estado) {
            if (estado.connectionState != ConnectionState.done) {
              return const EstadoOperacion(
                tipo: TipoEstadoOperacion.carga,
                mensaje: 'Cargando registros…',
              );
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
