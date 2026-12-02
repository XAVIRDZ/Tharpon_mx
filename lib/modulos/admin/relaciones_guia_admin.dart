import 'package:flutter/material.dart';

import '../../compartido/modelos/relacion_guia.dart';
import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/estado_operacion.dart';
import '../../compartido/widgets/portada_modulo.dart';
import 'modulos_admin.dart';
import 'repositorio_admin.dart';

typedef _Relacion = (Set<String>?, List<FilaAdmin>);

class RelacionesGuiaAdmin extends StatelessWidget {
  const RelacionesGuiaAdmin({
    super.key,
    required this.repo,
    required this.especie,
  });

  final RepositorioAdmin repo;
  final FilaAdmin especie;

  @override
  Widget build(BuildContext context) => pantallaCliente(
    'Relaciones de especie',
    DefaultTabController(
      length: RelacionGuia.values.length,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: PortadaModulo(
              titulo: textoRegistro(ModuloAdmin.especies, especie),
              icono: Icons.link_rounded,
            ),
          ),
          const TabBar(
            tabs: [
              Tab(text: 'Consejos'),
              Tab(text: 'Equipo'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                for (final tipo in RelacionGuia.values)
                  _Vinculos(
                    repo: repo,
                    especieId: especie['id'] as String,
                    tipo: tipo,
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Vinculos extends StatefulWidget {
  const _Vinculos({
    required this.repo,
    required this.especieId,
    required this.tipo,
  });

  final RepositorioAdmin repo;
  final String especieId;
  final RelacionGuia tipo;

  @override
  State<_Vinculos> createState() => _VinculosState();
}

class _VinculosState extends State<_Vinculos> {
  String _busqueda = '';
  bool _ocupado = false;

  Future<_Relacion> _cargar() async {
    final ids = await widget.repo.relacionesGuia(widget.especieId, widget.tipo);
    return (
      ids,
      ids == null ? <FilaAdmin>[] : await widget.repo.opcionesGuia(widget.tipo),
    );
  }

  Future<void> _cambiar(
    String destino,
    bool asociar,
    Future<void> Function() recargar,
  ) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      await widget.repo.guardarRelacionGuia(
        widget.especieId,
        widget.tipo,
        destino,
        asociar,
      );
      if (mounted) await recargar();
    } catch (_) {
      if (mounted) avisoCliente(context, 'No se pudo guardar la relación.');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => ConsultaCliente<_Relacion>(
    cargar: _cargar,
    builder: (context, datos, recargar) {
      final (ids, opciones) = datos;
      if (ids == null) {
        return const ListaCliente(
          children: [
            PanelEstadoApp(
              tipo: TipoEstadoOperacion.vacio,
              mensaje: 'La edición de estas relaciones se habilita al instalar la migración.',
            ),
          ],
        );
      }
      final visibles = opciones.where(
        (fila) => coincideBusqueda([dato(fila, 'nombre')], _busqueda),
      );
      return ListaCliente(
        actualizar: recargar,
        children: [
          TarjetaApp(
            child: TextField(
              onChanged: (valor) => setState(() => _busqueda = valor),
              decoration: InputDecoration(
                labelText: widget.tipo == RelacionGuia.equipo
                    ? 'Buscar categoría'
                    : 'Buscar consejo',
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          if (visibles.isEmpty)
            const PanelEstadoApp(
              tipo: TipoEstadoOperacion.vacio,
              mensaje: 'No hay coincidencias.',
            ),
          for (final fila in visibles)
            TarjetaApp(
              relleno: EdgeInsets.zero,
              child: CheckboxListTile(
                title: Text(dato(fila, 'nombre')),
                value: ids.contains(fila['id']),
                onChanged: _ocupado
                    ? null
                    : (valor) => _cambiar(
                        fila['id'] as String,
                        valor == true,
                        recargar,
                      ),
              ),
            ),
        ],
      );
    },
  );
}
