import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../compartido/servicios/repositorio_cliente.dart';
import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/estado_operacion.dart';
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
    final archivo = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (archivo == null || !mounted) return false;
    if (await archivo.length() > 5 * 1024 * 1024) {
      throw const FormatException('Selecciona JPG, PNG o WebP de hasta 5 MB.');
    }
    final bytes = await archivo.readAsBytes();
    if (!mounted) return false;
    await widget.repo.adjuntarFoto(widget.modulo, _id, bytes);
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
    final id = await showDialog<String>(
      context: context,
      useRootNavigator: false,
      builder: (context) => SimpleDialog(
        title: const Text('Asociar especie'),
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
      EncabezadoApp(titulo: textoRegistro(widget.modulo, widget.fila)),
      BotonPrincipal(texto: accion, alPulsar: _ocupado ? null : agregar),
      if (_ocupado) const LinearProgressIndicator(),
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
          Card(
            child: ListTile(
              title: Text('Foto ${indice + 1}'),
              leading: SizedBox.square(
                dimension: 48,
                child: FotoCliente(repo: _visual, ruta: foto.ruta),
              ),
              trailing: IconButton(
                tooltip: 'Quitar foto del registro',
                icon: const Icon(Icons.link_off),
                onPressed: _ocupado
                    ? null
                    : () => _operar(() async {
                        await widget.repo.desvincularFoto(
                          widget.modulo,
                          _id,
                          foto,
                        );
                        return true;
                      }, recargar),
              ),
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
          Card(
            child: ListTile(
              title: Text(especie['nombre'] as String),
              trailing: IconButton(
                tooltip: 'Desvincular especie',
                icon: const Icon(Icons.link_off),
                onPressed: _ocupado
                    ? null
                    : () => _operar(() async {
                        await widget.repo.desvincularEspecie(
                          _id,
                          especie['id'] as String,
                        );
                        return true;
                      }, recargar),
              ),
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
