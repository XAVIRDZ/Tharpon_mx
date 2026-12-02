import 'package:flutter/material.dart';

import '../../nucleo/colores_app.dart';
import '../../nucleo/medidas_app.dart';
import '../servicios/repositorio_cliente.dart';
import 'contenido_cliente.dart';
import 'logo_tarpon.dart';
import 'cristal_app.dart';

class EncabezadoNavegacion extends StatelessWidget
    implements PreferredSizeWidget {
  const EncabezadoNavegacion({
    super.key,
    required this.abrirMenu,
    required this.abrirPerfil,
    this.repoPerfil,
  });

  final VoidCallback abrirMenu, abrirPerfil;
  final RepositorioCliente? repoPerfil;
  @override
  Size get preferredSize => const Size.fromHeight(62);

  @override
  Widget build(BuildContext context) => AppBar(
    automaticallyImplyLeading: false,
    flexibleSpace: SuperficieCristal.encabezado,
    toolbarHeight: preferredSize.height,
    titleSpacing: MedidasApp.margenPantalla,
    title: Row(
      children: [
        _AccionEncabezado(
          key: const Key('boton_menu'),
          etiqueta: 'Abrir menú',
          alPulsar: abrirMenu,
          icono: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 20,
                height: 2,
                child: ColoredBox(color: ColoresApp.textoPrincipal),
              ),
              SizedBox(height: 5),
              SizedBox(
                width: 14,
                height: 2,
                child: ColoredBox(color: ColoresApp.textoPrincipal),
              ),
              SizedBox(height: 5),
              SizedBox(
                width: 20,
                height: 2,
                child: ColoredBox(color: ColoresApp.textoPrincipal),
              ),
            ],
          ),
        ),
        const Expanded(
          child: Center(
            child: LogoTharpon(
              ancho: 106,
              alto: 56,
              variante: VarianteLogo.fondoOscuro,
            ),
          ),
        ),
        _AccionEncabezado(
          key: const Key('boton_perfil'),
          etiqueta: 'Abrir perfil',
          alPulsar: abrirPerfil,
          circular: true,
          icono: AvatarEncabezado(repo: repoPerfil),
        ),
      ],
    ),
  );
}

class AvatarEncabezado extends StatefulWidget {
  const AvatarEncabezado({super.key, required this.repo});

  final RepositorioCliente? repo;

  @override
  State<AvatarEncabezado> createState() => _AvatarEncabezadoState();
}

class _AvatarEncabezadoState extends State<AvatarEncabezado> {
  static const _alternativa = Icon(Icons.person_outline_rounded, size: 22);

  @override
  void initState() {
    super.initState();
    widget.repo?.perfil().ignore();
  }

  @override
  void didUpdateWidget(covariant AvatarEncabezado oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.repo != oldWidget.repo) widget.repo?.perfil().ignore();
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    if (repo == null) return _alternativa;
    return ValueListenableBuilder(
      valueListenable: repo.avatar,
      builder: (context, ruta, _) {
        if (ruta == null || !ruta.startsWith('${repo.usuarioId}/')) {
          return _alternativa;
        }
        return ClipOval(
          child: SizedBox.square(
            dimension: 30,
            child: FotoCliente(
              key: ValueKey((repo, ruta)),
              repo: repo,
              ruta: ruta,
              personal: true,
              alternativa: const Center(child: _alternativa),
            ),
          ),
        );
      },
    );
  }
}

class _AccionEncabezado extends StatelessWidget {
  const _AccionEncabezado({
    super.key,
    required this.etiqueta,
    required this.alPulsar,
    required this.icono,
    this.circular = false,
  });

  final String etiqueta;
  final VoidCallback alPulsar;
  final Widget icono;
  final bool circular;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: etiqueta,
    onPressed: alPulsar,
    icon: CristalAccion(circular: circular, child: icono),
    style: IconButton.styleFrom(
      padding: EdgeInsets.zero,
      fixedSize: const Size.square(MedidasApp.altoControl),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          circular ? MedidasApp.altoControl : MedidasApp.radioDialogo,
        ),
      ),
    ),
  );
}
