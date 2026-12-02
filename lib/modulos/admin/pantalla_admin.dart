import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../compartido/servicios/servicio_autenticacion.dart';
import '../../compartido/widgets/dialogo_cierre_sesion.dart';
import '../../compartido/widgets/cristal_app.dart';
import '../../compartido/widgets/logo_tarpon.dart';
import '../../compartido/widgets/movimiento_cristal.dart';
import '../../compartido/widgets/contenido_cliente.dart';
import '../../nucleo/medidas_app.dart';
import '../../compartido/servicios/repositorio_cliente.dart';
import '../../compartido/widgets/encabezado_navegacion.dart';
import '../perfil/pantalla_perfil.dart';
import 'configuracion_tienda.dart';
import 'dashboard_admin.dart';
import 'modulos_admin.dart';
import 'pantalla_gestion_admin.dart';
import 'repositorio_admin.dart';
import '../../compartido/widgets/retroceso_app.dart';

enum _Accion { inicio, configuracion, salir }

class PantallaAdmin extends StatefulWidget {
  const PantallaAdmin({
    super.key,
    required this.perfil,
    required this.cerrarSesion,
    this.repositorio,
    this.cliente,
  });

  final PerfilAutenticado perfil;
  final Future<void> Function() cerrarSesion;
  final RepositorioAdmin? repositorio;
  final SupabaseClient? cliente;

  @override
  State<PantallaAdmin> createState() => _PantallaAdminState();
}

class _PantallaAdminState extends State<PantallaAdmin> {
  ModuloAdmin? _modulo;
  final _visitados = <ModuloAdmin>{};
  late final RepositorioCliente? _perfilRepo = widget.cliente == null
      ? null
      : RepositorioCliente(widget.cliente!, widget.perfil.id);

  @override
  void dispose() {
    _perfilRepo?.dispose();
    super.dispose();
  }

  Future<void> _abrirMenu() async {
    final opcion = await abrirPanelLateralCristal<Enum>(
      context,
      contenido: (context) => SafeArea(
        minimum: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 278,
            child: SuperficieCristal(
              radio: MedidasApp.amplio,
              flotante: true,
              difuminar: true,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(MedidasApp.normal),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const LogoTharpon(
                          ancho: 92,
                          alto: 48,
                          variante: VarianteLogo.fondoOscuro,
                        ),
                        IconButton(
                          tooltip: 'Cerrar menú',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    for (final (destino, titulo, icono, seleccionado) in [
                      (
                        _Accion.inicio,
                        'Inicio',
                        Icons.home_outlined,
                        _modulo == null,
                      ),
                      if (widget.repositorio != null)
                        for (final modulo in ModuloAdmin.values)
                          (
                            modulo,
                            modulo.titulo,
                            modulo.icono,
                            _modulo == modulo,
                          ),
                      if (widget.cliente != null)
                        (
                          _Accion.configuracion,
                          'Configuración de tienda',
                          Icons.storefront_outlined,
                          false,
                        ),
                    ])
                      ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            MedidasApp.radioControl,
                          ),
                        ),
                        selected: seleccionado,
                        selectedTileColor: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHigh,
                        leading: Icon(icono),
                        title: Text(titulo),
                        onTap: () => Navigator.pop(context, destino),
                      ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.logout),
                      title: const Text('Cerrar sesión'),
                      onTap: () => Navigator.pop(context, _Accion.salir),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted && opcion != null) _seleccionar(opcion);
  }

  void _seleccionar(Enum opcion) {
    switch (opcion) {
      case _Accion.salir:
        confirmarCierreSesion(context, widget.cerrarSesion, detalle: null);
      case _Accion.inicio:
        setState(() => _modulo = null);
      case _Accion.configuracion:
        if (widget.cliente case final cliente?) {
          abrirCliente<void>(
            context,
            pantallaCliente(
              'Configuración de tienda',
              ConfiguracionTienda(cliente: cliente),
            ),
          );
        }
      case final ModuloAdmin modulo:
        setState(() {
          _visitados.add(modulo);
          _modulo = modulo;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repositorio;
    final modulo = _modulo;
    return RetrocesoInicio(
      enInicio: modulo == null,
      volver: () => setState(() => _modulo = null),
      child: Scaffold(
        appBar: AppBar(
          flexibleSpace: SuperficieCristal.encabezado,
          leading: IconButton(
            tooltip: 'Menú administrativo',
            onPressed: _abrirMenu,
            icon: const CristalAccion(
              child: Icon(Icons.menu_rounded, size: 22),
            ),
          ),
          title: const LogoTharpon(
            ancho: 92,
            alto: 52,
            variante: VarianteLogo.fondoOscuro,
          ),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'Perfil administrativo',
              icon: CristalAccion(
                circular: true,
                child: AvatarEncabezado(repo: _perfilRepo),
              ),
              onPressed: () => abrirCliente<void>(
                context,
                PantallaPerfil(
                  perfil: widget.perfil,
                  repo: _perfilRepo,
                  cerrarSesion: widget.cerrarSesion,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: EntradaModulo(
            modulo: modulo ?? _Accion.inicio,
            child: IndexedStack(
              index: modulo == null ? 0 : modulo.index + 1,
              children: [
                TickerMode(
                  enabled: modulo == null,
                  child: repo != null
                      ? DashboardAdmin(repositorio: repo)
                      : const ListaCliente(children: [DashboardAdmin.portada]),
                ),
                for (final destino in ModuloAdmin.values)
                  TickerMode(
                    enabled: modulo == destino,
                    child: repo != null && _visitados.contains(destino)
                        ? PantallaGestionAdmin(modulo: destino, repo: repo)
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
