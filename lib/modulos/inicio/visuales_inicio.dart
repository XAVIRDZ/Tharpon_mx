import 'package:flutter/material.dart';

import '../../nucleo/medidas_app.dart';

class EntradaInicio extends StatelessWidget {
  const EntradaInicio({super.key, required this.orden, required this.child});

  final int orden;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final espera = orden * 45;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 260 + espera),
      curve: Interval(espera / (260 + espera), 1, curve: MovimientoApp.salida),
      child: child,
      builder: (_, valor, child) => Transform.translate(
        offset: Offset(0, 10 * (1 - valor)),
        child: Opacity(opacity: valor, child: child),
      ),
    );
  }
}

class IconoClimaInicio extends StatelessWidget {
  const IconoClimaInicio({super.key, required this.codigo, required this.dia});

  final double? codigo;
  final bool dia;

  @override
  Widget build(BuildContext context) {
    final (icono, color) = switch (codigo?.toInt() ?? -1) {
      0 =>
        dia
            ? (Icons.wb_sunny_rounded, const Color(0xfff7cf83))
            : (Icons.nightlight_round, const Color(0xffb9d8ff)),
      1 || 2 =>
        dia
            ? (Icons.wb_cloudy_outlined, const Color(0xffd4e9f4))
            : (Icons.nights_stay_outlined, const Color(0xffb9d8ff)),
      3 => (Icons.cloud_rounded, const Color(0xffc4d4dd)),
      45 || 48 => (Icons.blur_on, const Color(0xffc4d4dd)),
      >= 95 => (Icons.thunderstorm_outlined, const Color(0xffd3bdff)),
      >= 71 && <= 77 ||
      85 ||
      86 => (Icons.ac_unit_rounded, const Color(0xffc3e9ff)),
      >= 51 => (Icons.water_drop_outlined, const Color(0xff9bd8fa)),
      _ => (Icons.device_thermostat, const Color(0xffd4e9f4)),
    };
    return ExcludeSemantics(
      child: EntradaInicio(
        key: ValueKey(icono),
        orden: 2,
        child: Icon(icono, size: 32, color: color),
      ),
    );
  }
}

class BannerEquipoInicio extends StatelessWidget {
  const BannerEquipoInicio({
    super.key,
    required this.titulo,
    required this.recurso,
    required this.alAbrir,
  });

  final String titulo, recurso;
  final VoidCallback alAbrir;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            recurso,
            fit: BoxFit.cover,
            alignment: const Alignment(0, .18),
            excludeFromSemantics: true,
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xf3111519),
                  Color(0x80111519),
                  Color(0x10111519),
                ],
                stops: [0, .56, 1],
              ),
            ),
          ),
        ),
        Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: alAbrir,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 104),
              child: Padding(
                padding: const EdgeInsets.all(MedidasApp.normal),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        titulo,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const Icon(
                      Icons.arrow_outward_rounded,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
