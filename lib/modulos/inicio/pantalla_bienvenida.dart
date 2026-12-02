import 'package:flutter/material.dart';

import '../../compartido/widgets/logo_tarpon.dart';
import '../../compartido/widgets/movimiento_cristal.dart';
import '../../nucleo/tema_app.dart';

import 'package:flutter/services.dart';

class PantallaBienvenida extends StatelessWidget {
  const PantallaBienvenida({super.key, this.admin = false});
  final bool admin;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: TemaApp.barraSistema,
    child: Scaffold(
      backgroundColor: const Color(0xff11151a),
      body: SafeArea(
        child: Center(
          child: Semantics(
            label: admin
                ? 'Iniciando Tharpon MX Admin'
                : 'Iniciando Tharpon MX',
            liveRegion: true,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ExcludeSemantics(
                  child: PulsoCristal(
                    trazo: TrazoCristal.ondas,
                    ancho: 340,
                    alto: 250,
                    pez: true,
                    color: admin
                        ? const Color(0xffd8b779)
                        : const Color(0xffb6d7e2),
                  ),
                ),
                const LogoTharpon(
                  ancho: 240,
                  alto: 150,
                  variante: VarianteLogo.fondoOscuro,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
