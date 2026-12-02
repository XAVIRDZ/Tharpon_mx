import 'package:flutter/material.dart';

import '../../compartido/servicios/limite_consulta.dart';

import '../../compartido/widgets/movimiento_cristal.dart';
import '../../compartido/widgets/retroceso_app.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../compartido/servicios/repositorio_cliente.dart';
import '../../compartido/servicios/servicio_autenticacion.dart';
import '../../compartido/widgets/dialogo_cierre_sesion.dart';
import '../../compartido/widgets/encabezado_navegacion.dart';
import '../../compartido/widgets/panel_geografico.dart';
import '../../nucleo/modulo_app.dart';
import '../clima/pantalla_clima.dart';
import '../consejos/pantalla_consejos.dart';
import '../equipamiento/pantalla_equipamiento.dart';
import '../especies/pantalla_especies.dart';
import '../inicio/pantalla_inicio.dart';
import '../mapa/pantalla_mapa.dart';
import '../mareas/pantalla_mareas.dart';
import '../perfil/pantalla_perfil.dart';
import 'menu_navegacion.dart';

class PantallaNavegacion extends StatefulWidget {
  const PantallaNavegacion({
    super.key,
    this.perfil,
    this.cerrarSesion,
    this.cliente,
  });

  final PerfilAutenticado? perfil;
  final Future<void> Function()? cerrarSesion;
  final SupabaseClient? cliente;

  @override
  State<PantallaNavegacion> createState() => _PantallaNavegacionState();
}

class _PantallaNavegacionState extends State<PantallaNavegacion> {
  ModuloApp _modulo = ModuloApp.inicio;
  bool _promociones = false;
  FilaCliente? _especieRelacionada;
  final _revisiones = <ModuloApp, int>{};
  final _visitados = {ModuloApp.inicio, ModuloApp.clima};
  final _equipo = GlobalKey<PantallaEquipamientoState>();
  late final RepositorioCliente? _repo =
      widget.cliente == null || widget.perfil == null
      ? null
      : RepositorioCliente(widget.cliente!, widget.perfil!.id);
  late final _entorno = EntornoGeo();
  late final _puntos = ValueNotifier<Future<List<FilaCliente>>>(
    consultaAcotada(() async => await _repo?.puntosPesca() ?? <FilaCliente>[])
      ..ignore(),
  );
  Future<void>? _actualizacionPuntos;

  @override
  void dispose() {
    _repo?.dispose();
    _entorno.dispose();
    _puntos.dispose();
    super.dispose();
  }

  void _seleccionar(
    ModuloApp modulo, {
    bool promociones = false,
    FilaCliente? especie,
  }) {
    if (_modulo == modulo &&
        _promociones == promociones &&
        _especieRelacionada?['id'] == especie?['id']) {
      return;
    }
    setState(() {
      _modulo = modulo;
      if (!_visitados.add(modulo) || modulo == ModuloApp.equipo) {
        _revisiones.update(modulo, (valor) => valor + 1, ifAbsent: () => 1);
      }
      _promociones = promociones;
      _especieRelacionada = especie;
    });
  }

  Future<void> _actualizarPuntos() {
    if (_actualizacionPuntos case final activa?) return activa;
    final repo = _repo;
    if (repo == null) return Future.value();
    final consulta = consultaAcotada(repo.puntosPesca);
    _puntos.value = consulta;
    return _actualizacionPuntos = consulta
        .then<void>((_) {}, onError: (Object _, StackTrace _) {})
        .whenComplete(() => _actualizacionPuntos = null);
  }

  void _abrirPerfil() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PantallaPerfil(
          perfil: widget.perfil,
          repo: _repo,
          cerrarSesion: widget.cerrarSesion,
        ),
      ),
    );
  }

  Future<void> _abrirMenu() async {
    final cerrarSesion = widget.cerrarSesion;
    final opcion = await abrirMenuNavegacion(
      context,
      actual: _modulo,
      permiteCerrarSesion: cerrarSesion != null,
    );
    if (!mounted) return;
    switch (opcion) {
      case final ModuloApp modulo:
        _seleccionar(modulo);
      case AccionMenu.perfil:
        _abrirPerfil();
      case AccionMenu.cerrarSesion when cerrarSesion != null:
        await confirmarCierreSesion(context, cerrarSesion);
    }
  }

  @override
  Widget build(BuildContext context) => RetrocesoInicio(
    enInicio: _modulo == ModuloApp.inicio,
    volver: () {
      if (_modulo == ModuloApp.equipo &&
          (_equipo.currentState?.volverAlCatalogo() ?? false)) {
        setState(() => _promociones = false);
        return;
      }
      _seleccionar(ModuloApp.inicio);
    },
    child: Scaffold(
      appBar: EncabezadoNavegacion(
        abrirMenu: _abrirMenu,
        abrirPerfil: _abrirPerfil,
        repoPerfil: _repo,
      ),
      body: EntradaModulo(
        modulo: _modulo,
        child: IndexedStack(
          index: _modulo.index,
          children:
              <Widget>[
                    PantallaInicio(
                      entorno: _entorno,
                      puntos: _puntos,
                      repo: _repo,
                      visible: _modulo == ModuloApp.inicio,
                      actualizarPuntos: _actualizarPuntos,
                      onAbrirModulo: _seleccionar,
                      onAbrirPromociones: () =>
                          _seleccionar(ModuloApp.equipo, promociones: true),
                    ),
                    if (_visitados.contains(ModuloApp.especies))
                      PantallaEspecies(
                        especieId: _modulo == ModuloApp.especies
                            ? (_especieRelacionada?['id'] as String?)
                            : null,
                        repo: _repo,
                        revision: _revisiones[ModuloApp.especies] ?? 0,
                        abrirRelacionado: (modulo, especie) =>
                            _seleccionar(modulo, especie: especie),
                      )
                    else
                      const SizedBox.shrink(),
                    PantallaClima(entorno: _entorno),
                    if (_visitados.contains(ModuloApp.mareas))
                      PantallaMareas(entorno: _entorno)
                    else
                      const SizedBox.shrink(),
                    if (_visitados.contains(ModuloApp.mapa))
                      PantallaMapa(
                        verEspecie: (id) => _seleccionar(
                          ModuloApp.especies,
                          especie: {'id': id},
                        ),
                        entorno: _entorno,
                        puntos: _puntos,
                        repo: _repo,
                        especieRelacionada: _modulo == ModuloApp.mapa
                            ? _especieRelacionada
                            : null,
                      )
                    else
                      const SizedBox.shrink(),
                    if (_visitados.contains(ModuloApp.equipo))
                      PantallaEquipamiento(
                        key: _equipo,
                        mostrarPromociones: _promociones,
                        repo: _repo,
                        revision: _revisiones[ModuloApp.equipo] ?? 0,
                        especieRelacionada: _modulo == ModuloApp.equipo
                            ? _especieRelacionada
                            : null,
                      )
                    else
                      const SizedBox.shrink(),
                    if (_visitados.contains(ModuloApp.consejos))
                      PantallaConsejos(
                        repo: _repo,
                        revision: _revisiones[ModuloApp.consejos] ?? 0,
                        especieRelacionada: _modulo == ModuloApp.consejos
                            ? _especieRelacionada
                            : null,
                      )
                    else
                      const SizedBox.shrink(),
                  ].indexed
                  .map(
                    (entrada) => TickerMode(
                      enabled: entrada.$1 == _modulo.index,
                      child: entrada.$2,
                    ),
                  )
                  .toList(),
        ),
      ),
    ),
  );
}
