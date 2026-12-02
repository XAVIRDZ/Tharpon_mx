import 'package:flutter/material.dart';

import '../../compartido/servicios/repositorio_cliente.dart';
import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/estado_operacion.dart';
import '../../compartido/widgets/portada_modulo.dart';
import 'dialogo_admin.dart';
import 'modulos_admin.dart';
import 'repositorio_admin.dart';

class VinculosAdmin extends StatefulWidget {
  const VinculosAdmin({
    super.key,
    required this.repo,
    required this.modulo,
    required this.fila,
    this.asociarEspecies = false,
  });

  final RepositorioAdmin repo;
  final ModuloAdmin modulo;
  final FilaAdmin fila;
  final bool asociarEspecies;

  @override
  State<VinculosAdmin> createState() => _VinculosAdminState();
}

class _VinculosAdminState extends State<VinculosAdmin> {
  late final RepositorioCliente _visual = widget.repo.catalogoVisual();
  bool _ocupado = false;
  bool? _transferida;
  String? _error;

  String get _id => widget.fila['id'] as String;

  Future<void> _operar(
    Future<bool> Function() accion,
    VoidCallback recargar,
  ) async {
    if (_ocupado) return;
    setState(() {
      _ocupado = true;
      _error = null;
      _transferida = null;
    });
    try {
      if (await accion() && mounted) recargar();
    } catch (error) {
      if (mounted) {
        setState(() => _error = mensajeGestion(error));
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<bool> _elegirFoto() async {
    final bytes = await seleccionarFotografia();
    if (!mounted || bytes == null) return false;
    final confirmar = await confirmarAdmin(
      context,
      titulo: 'Previsualizar fotografía',
      mensaje: 'Confirma la imagen para guardarla en el registro.',
      accion: 'Guardar foto',
      vistaPrevia: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 210,
          child: Image.memory(bytes, fit: BoxFit.contain),
        ),
      ),
    );
    if (confirmar != true || !mounted) return false;
    setState(() => _transferida = false);
    await widget.repo.adjuntarFoto(
      widget.modulo,
      _id,
      bytes,
      alTransferir: () {
        if (mounted) setState(() => _transferida = true);
      },
    );
    return true;
  }

  Future<bool> _elegirEspecie(List<FilaAdmin> asociadas) async {
    final opciones = await widget.repo.opciones(ReferenciaAdmin.especies);
    if (!mounted) return false;
    final ids = asociadas.map((fila) => fila['id']).toSet();
    final disponibles = opciones.where((fila) => !ids.contains(fila['id']));
    if (disponibles.isEmpty) {
      avisoCliente(context, 'No hay más especies disponibles para asociar.');
      return false;
    }
    final id = await abrirDialogoAdmin<String>(
      context,
      titulo: 'Asociar especie',
      contenido: (context) => Column(
        children: [
          for (final fila in disponibles)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, fila['id'] as String),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(fila['nombre'] as String),
              ),
            ),
        ],
      ),
    );
    if (id == null || !mounted) return false;
    await widget.repo.asociarEspecie(_id, id);
    return true;
  }

  Widget _lista({
    required String accion,
    required VoidCallback agregar,
    required String vacio,
    required List<Widget> datos,
  }) => ListaCliente(
    children: [
      PortadaModulo(
        titulo: textoRegistro(widget.modulo, widget.fila),
        icono: widget.asociarEspecies
            ? Icons.set_meal_outlined
            : Icons.photo_library_outlined,
        accion: BotonPrincipal(
          texto: accion,
          icono: widget.asociarEspecies
              ? Icons.add_link
              : Icons.add_photo_alternate_outlined,
          alPulsar: _ocupado ? null : agregar,
        ),
      ),
      if (_ocupado)
        if (_transferida case final transferida?)
          ProgresoImagenCristal(transferida: transferida)
        else
          const CargaPez(),
      if (_error case final error?)
        EstadoOperacion(tipo: TipoEstadoOperacion.error, mensaje: error),
      if (datos.isEmpty)
        EstadoOperacion(tipo: TipoEstadoOperacion.vacio, mensaje: vacio),
      ...datos,
    ],
  );

  Widget _fotos() => ConsultaCliente<List<FotoAdmin>>(
    cargar: () => widget.repo.fotos(widget.modulo, _id),
    builder: (_, fotos, recargar) => _lista(
      accion: widget.modulo != ModuloAdmin.productos && fotos.isNotEmpty
          ? 'Reemplazar foto'
          : 'Añadir foto',
      agregar: () => _operar(_elegirFoto, recargar),
      vacio: 'El registro aún no tiene fotografías.',
      datos: [
        for (final (indice, foto) in fotos.indexed)
          TarjetaVisualCliente(
            key: ValueKey(foto.id),
            titulo: 'Foto ${indice + 1}',
            icono: Icons.photo_outlined,
            alturaFoto: 170,
            foto: FotoCliente(repo: _visual, ruta: foto.ruta),
            alAbrir: () => abrirDialogoAdmin<void>(
              context,
              titulo: 'Foto ${indice + 1}',
              contenido: (_) => SizedBox(
                height: 260,
                child: FotoCliente(repo: _visual, ruta: foto.ruta),
              ),
            ),
            accion: IconButton(
              tooltip: 'Quitar foto del registro',
              icon: const Icon(Icons.link_off),
              onPressed: _ocupado
                  ? null
                  : () => _operar(() async {
                      final confirmar = await confirmarAdmin(
                        context,
                        titulo: 'Quitar fotografía',
                        mensaje: 'Se retirará la fotografía de este registro.',
                        accion: 'Quitar foto',
                      );
                      if (confirmar != true || !mounted) return false;
                      await widget.repo.desvincularFoto(
                        widget.modulo,
                        _id,
                        foto,
                      );
                      return true;
                    }, recargar),
            ),
          ),
      ],
    ),
  );

  Widget _especies() => ConsultaCliente<List<FilaAdmin>>(
    cargar: () => widget.repo.especiesDePunto(_id),
    builder: (_, especies, recargar) => _lista(
      accion: 'Asociar especie',
      agregar: () => _operar(() => _elegirEspecie(especies), recargar),
      vacio: 'El punto aún no tiene especies asociadas.',
      datos: [
        for (final especie in especies)
          FichaCliente(
            titulo: especie['nombre'] as String,
            icono: Icons.set_meal_outlined,
            accion: IconButton(
              tooltip: 'Desvincular especie',
              icon: const Icon(Icons.link_off),
              onPressed: _ocupado
                  ? null
                  : () => _operar(() async {
                      final confirmar = await confirmarAdmin(
                        context,
                        titulo: 'Desvincular especie',
                        mensaje:
                            'Se quitará la asociación con este punto de pesca.',
                        accion: 'Desvincular',
                      );
                      if (confirmar != true || !mounted) return false;
                      await widget.repo.desvincularEspecie(
                        _id,
                        especie['id'] as String,
                      );
                      return true;
                    }, recargar),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_ocupado,
    child: pantallaCliente(
      widget.asociarEspecies ? 'Especies del punto' : 'Fotografías',
      widget.asociarEspecies ? _especies() : _fotos(),
    ),
  );
}
