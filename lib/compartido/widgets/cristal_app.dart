import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../nucleo/medidas_app.dart';

class FondoCristal extends StatelessWidget {
  const FondoCristal({super.key, required this.child, this.animar = false});

  final Widget child;
  final bool animar;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff0a0b0c), Color(0xff25282c), Color(0xff101113)],
            stops: [0, .56, 1],
          ),
        ),
      ),
      _CorrientesCristal(
        animar: animar && !MediaQuery.disableAnimationsOf(context),
      ),
      child,
    ],
  );
}

class _CorrientesCristal extends StatefulWidget {
  const _CorrientesCristal({required this.animar});

  final bool animar;

  @override
  State<_CorrientesCristal> createState() => _CorrientesCristalState();
}

class _CorrientesCristalState extends State<_CorrientesCristal> {
  final _fase = ValueNotifier(0.0);
  late final AppLifecycleListener _ciclo;
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    _ciclo = AppLifecycleListener(onStateChange: _sincronizar);
    _sincronizar(WidgetsBinding.instance.lifecycleState);
  }

  @override
  void didUpdateWidget(covariant _CorrientesCristal anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.animar != widget.animar) {
      _sincronizar(WidgetsBinding.instance.lifecycleState);
    }
  }

  void _sincronizar(AppLifecycleState? estado) {
    if (!widget.animar ||
        (estado != null && estado != AppLifecycleState.resumed)) {
      _reloj?.cancel();
      _reloj = null;
      if (!widget.animar) _fase.value = 0;
      return;
    }
    _reloj ??= Timer.periodic(const Duration(milliseconds: 100), (_) {
      _fase.value = (_fase.value + 1) % 480;
    });
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _ciclo.dispose();
    _fase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRect(
    child: ValueListenableBuilder(
      valueListenable: _fase,
      child: const RepaintBoundary(
        child: CustomPaint(painter: _LuzAgua(), isComplex: true),
      ),
      builder: (_, fase, child) {
        final angulo = fase * 2 * math.pi / 480;
        return Transform.translate(
          offset: Offset(8 * math.sin(angulo), 6 * (math.cos(angulo) - 1)),
          child: child,
        );
      },
    ),
  );
}

class _LuzAgua extends CustomPainter {
  const _LuzAgua();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (size.isEmpty) return;
    final ancho = math.min(w, 650.0);
    final principal = Path()
      ..moveTo(-.32 * w, .19 * h)
      ..cubicTo(.12 * w, -.10 * h, .53 * w, .05 * h, .87 * w, .38 * h)
      ..cubicTo(1.08 * w, .58 * h, .87 * w, .83 * h, .54 * w, 1.12 * h);
    final secundaria = Path()
      ..moveTo(-.22 * w, .44 * h)
      ..cubicTo(.39 * w, .41 * h, .52 * w, .55 * h, .42 * w, .73 * h)
      ..cubicTo(.31 * w, .9 * h, .05 * w, .94 * h, -.12 * w, 1.04 * h);
    final metal = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x987d8289), Color(0x9471777d), Color(0x3e454a50)],
    ).createShader(Offset.zero & size);
    final luz = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = ancho * .23
      ..shader = metal
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, ancho * .09);
    canvas.drawPath(principal, luz);
    luz
      ..strokeWidth = ancho * .27
      ..shader = null
      ..color = const Color(0x5f62686f);
    canvas.drawPath(secundaria, luz);
    final brillo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ancho * .035
      ..color = const Color(0x325c646d)
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, ancho * .032);
    canvas.drawPath(principal, brillo);
  }

  @override
  bool shouldRepaint(_LuzAgua oldDelegate) => false;
}

Future<T?> abrirPanelLateralCristal<T>(
  BuildContext context, {
  required WidgetBuilder contenido,
}) => showGeneralDialog<T>(
  context: context,
  useRootNavigator: false,
  barrierDismissible: true,
  barrierLabel: 'Cerrar menú',
  barrierColor: const Color(0x73000000),
  transitionDuration: MovimientoApp.duracion(context, MovimientoApp.menu),
  transitionBuilder: (context, animacion, _, child) => SlideTransition(
    position: Tween(begin: const Offset(-1, 0), end: Offset.zero).animate(
      CurvedAnimation(
        parent: animacion,
        curve: MovimientoApp.salida,
        reverseCurve: MovimientoApp.entrada,
      ),
    ),
    child: child,
  ),
  pageBuilder: (context, _, _) => contenido(context),
);

class SuperficieCristal extends StatelessWidget {
  const SuperficieCristal({
    super.key,
    required this.child,
    this.radio = MedidasApp.radioTarjeta,
    this.flotante = false,
    this.barra = false,
    this.difuminar = false,
  });

  final Widget child;
  final double radio;
  final bool flotante, barra, difuminar;

  static const encabezado = SuperficieCristal(
    barra: true,
    child: SizedBox.expand(),
  );

  static final _filtro = ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12);

  static const reflejoBorde = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xb5ffffff),
      Color(0x46ffffff),
      Color(0x12ffffff),
      Color(0x55ffffff),
    ],
    stops: [0, .24, .68, 1],
  );

  static const luzInterior = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x35ffffff),
      Color(0x0effffff),
      Color(0x21000000),
      Color(0x15ffffff),
    ],
    stops: [0, .24, .76, 1],
  );

  @override
  Widget build(BuildContext context) {
    final contraste = MediaQuery.highContrastOf(context);
    if (barra) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              contraste ? const Color(0xff1a1b1e) : const Color(0x73101316),
              const Color(0x00101316),
            ],
          ),
        ),
        child: child,
      );
    }
    final borde = BorderRadius.circular(radio);
    final contenido = DecoratedBox(
      decoration: BoxDecoration(
        color: contraste ? const Color(0xff202124) : const Color(0x84202226),
        gradient: contraste ? null : luzInterior,
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borde,
        boxShadow: flotante
            ? const [
                BoxShadow(
                  color: Color(0x9a000000),
                  blurRadius: 26,
                  offset: Offset(0, 12),
                ),
              ]
            : const [],
      ),
      child: ClipRRect(
        borderRadius: borde,
        child: ReflejoCristal(
          radio: radio,
          child: difuminar && !contraste
              ? BackdropFilter(filter: _filtro, child: contenido)
              : contenido,
        ),
      ),
    );
  }
}

class CristalAccion extends StatelessWidget {
  const CristalAccion({super.key, required this.child, this.circular = false});

  final Widget child;
  final bool circular;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 36,
    child: SuperficieCristal(
      radio: circular ? 18 : 12,
      child: Center(child: child),
    ),
  );
}

class ReflejoCristal extends StatelessWidget {
  const ReflejoCristal({super.key, required this.radio, required this.child});

  final double radio;
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.highContrastOf(context)
      ? child
      : CustomPaint(foregroundPainter: _BordeCristal(radio), child: child);
}

class _BordeCristal extends CustomPainter {
  const _BordeCristal(this.radio);

  final double radio;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final marco = Offset.zero & size;
    final pintura = Paint()
      ..shader = SuperficieCristal.reflejoBorde.createShader(marco)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(
      RRect.fromRectAndRadius(marco.deflate(.5), Radius.circular(radio)),
      pintura,
    );
    pintura.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x26ffffff), Color(0x00000000), Color(0x52000000)],
    ).createShader(marco);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        marco.deflate(1.6),
        Radius.circular(math.max(0, radio - 1)),
      ),
      pintura,
    );
  }

  @override
  bool shouldRepaint(_BordeCristal oldDelegate) => oldDelegate.radio != radio;
}
