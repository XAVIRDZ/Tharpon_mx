import 'package:flutter/material.dart';

import '../../compartido/servicios/servicio_autenticacion.dart';
import '../../compartido/widgets/dialogo_cierre_sesion.dart';
import '../../compartido/widgets/logo_tarpon.dart';
import '../../nucleo/colores_app.dart';
import '../../nucleo/medidas_app.dart';
import '../perfil/pantalla_perfil.dart';
import 'dashboard_admin.dart';
import 'modulos_admin.dart';
import 'pantalla_gestion_admin.dart';
import 'repositorio_admin.dart';

enum _Accion { inicio, salir }

class PantallaAdmin extends StatefulWidget {
  const PantallaAdmin({
    super.key,
    required this.perfil,
    required this.cerrarSesion,
    this.repositorio,
  });

  final PerfilAutenticado perfil;
  final Future<void> Function() cerrarSesion;
  final RepositorioAdmin? repositorio;

  @override
  State<PantallaAdmin> createState() => _PantallaAdminState();
}

class _PantallaAdminState extends State<PantallaAdmin> {
  ModuloAdmin? _modulo;

  void _seleccionar(Enum opcion) {
    switch (opcion) {
      case _Accion.salir:
        confirmarCierreSesion(context, widget.cerrarSesion, detalle: null);
      case _Accion.inicio:
        setState(() => _modulo = null);
      case final ModuloAdmin modulo:
        setState(() => _modulo = modulo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repositorio;
    final modulo = _modulo;
    return PopScope(
      canPop: modulo == null,
      onPopInvokedWithResult: (salio, _) {
        if (!salio && _modulo != null) setState(() => _modulo = null);
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: ColoresApp.tarjeta,
          leading: PopupMenuButton<Enum>(
            tooltip: 'Menú administrativo',
            position: PopupMenuPosition.under,
            icon: const Icon(Icons.menu_rounded),
            onSelected: _seleccionar,
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: _Accion.inicio,
                child: ListTile(
                  leading: Icon(Icons.home_outlined),
                  title: Text('Inicio'),
                ),
              ),
              if (repo != null)
                for (final destino in ModuloAdmin.values)
                  PopupMenuItem(
                    value: destino,
                    child: ListTile(
                      leading: Icon(destino.icono),
                      selected: destino == modulo,
                      title: Text(destino.titulo),
                    ),
                  ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: _Accion.salir,
                child: ListTile(
                  leading: Icon(Icons.logout),
                  title: Text('Cerrar sesión'),
                ),
              ),
            ],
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
              icon: const Icon(Icons.account_circle_outlined),
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => PantallaPerfil(
                    perfil: widget.perfil,
                    cerrarSesion: widget.cerrarSesion,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: AnimatedSwitcher(
            duration: MovimientoApp.duracion(context, MovimientoApp.pantalla),
            child: modulo != null && repo != null
                ? PantallaGestionAdmin(
                    key: ValueKey(modulo),
                    modulo: modulo,
                    repo: repo,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                        child: Text(
                          'Panel administrativo',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      if (repo != null)
                        Expanded(child: DashboardAdmin(repositorio: repo)),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
