import 'package:flutter/material.dart';

import '../../nucleo/colores_app.dart';
import '../../nucleo/medidas_app.dart';
import 'controles_app.dart';

class TarjetaResumen extends StatelessWidget {
  const TarjetaResumen({
    super.key,
    required this.etiqueta,
    required this.icono,
    required this.child,
    this.accion,
    this.alPulsar,
    this.altoMinimo = 0,
    this.degradado,
  });

  final String etiqueta;
  final IconData icono;
  final Widget child;
  final String? accion;
  final VoidCallback? alPulsar;
  final double altoMinimo;
  final Gradient? degradado;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: altoMinimo),
      child: TarjetaApp(
        borde: ColoresApp.borde,
        alPulsar: alPulsar,
        degradado: degradado,
        relleno: const EdgeInsets.all(MedidasApp.normal),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: MedidasApp.pequeno,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: Icon(icono, size: MedidasApp.iconoCampo),
                ),
                const SizedBox(width: MedidasApp.pequeno),
                Expanded(
                  child: Text(
                    etiqueta,
                    style: texto.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
            child,
            if (accion case final etiquetaAccion?)
              Row(
                children: [
                  Flexible(
                    child: Text(etiquetaAccion, style: texto.titleSmall),
                  ),
                  const SizedBox(width: MedidasApp.pequeno),
                  const ExcludeSemantics(
                    child: Icon(Icons.arrow_forward, size: 16),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
