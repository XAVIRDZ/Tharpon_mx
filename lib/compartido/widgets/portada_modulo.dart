import 'package:flutter/material.dart';

import '../../nucleo/medidas_app.dart';
import 'controles_app.dart';
import 'estado_operacion.dart';

class SelloModulo extends StatelessWidget {
  const SelloModulo({super.key, required this.icono});

  final IconData icono;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: 42,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0x45d4edee), Color(0x15151c20)],
          ),
          borderRadius: BorderRadius.circular(MedidasApp.radioControl),
          border: Border.all(color: const Color(0x42ffffff)),
        ),
        child: Icon(icono, color: const Color(0xffd0e8e8), size: 22),
      ),
    ),
  );
}

class PortadaModulo extends StatelessWidget {
  const PortadaModulo({
    super.key,
    required this.titulo,
    required this.icono,
    this.descripcion,
    this.foto,
    this.accion,
  });

  final String titulo;
  final IconData icono;
  final String? descripcion, foto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) => AparicionApp(
    child: TarjetaApp(
      relleno: EdgeInsets.zero,
      degradado: const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0x804a6269), Color(0x24222a2d), Color(0x38202020)],
      ),
      child: Stack(
        children: [
          if (foto case final recurso?)
            Positioned.fill(
              child: Image.asset(
                recurso,
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                excludeFromSemantics: true,
              ),
            ),
          if (foto != null)
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xf014171a),
                      Color(0xcc14171a),
                      Color(0x3014171a),
                    ],
                    stops: [0, .58, 1],
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(MedidasApp.interiorTarjeta),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: MedidasApp.medio,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: MedidasApp.medio,
                  children: [
                    SelloModulo(icono: icono),
                    Expanded(
                      child: EncabezadoApp(
                        titulo: titulo,
                        descripcion: descripcion,
                        destacado: true,
                      ),
                    ),
                  ],
                ),
                ?accion,
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
