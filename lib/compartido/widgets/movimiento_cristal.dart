import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../nucleo/medidas_app.dart';
import 'logo_tarpon.dart';

enum TrazoCristal { ondas, anillo, marea, tarjetas, lista, avance, nado }

class PulsoCristal extends StatefulWidget {
  const PulsoCristal({
    super.key,
    required this.trazo,
    required this.ancho,
    required this.alto,
    this.color = const Color(0xffb6d7e2),
    this.pez = false,
  });

  final TrazoCristal trazo;
  final double ancho, alto;
  final Color color;
  final bool pez;

  @override
  State<PulsoCristal> createState() => _PulsoCristalState();
}

class _PulsoCristalState extends State<PulsoCristal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fase;
  late final AppLifecycleListener _ciclo;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _fase = AnimationController(vsync: this);
    _ciclo = AppLifecycleListener(onStateChange: _sincronizar);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reducir = MediaQuery.disableAnimationsOf(context);
    _visible = TickerMode.valuesOf(context).enabled && !reducir;
    if (reducir) _fase.value = 0;
    _sincronizar(WidgetsBinding.instance.lifecycleState);
  }

  void _sincronizar(AppLifecycleState? estado) {
    if (!_visible || (estado != null && estado != AppLifecycleState.resumed)) {
      _fase.stop();
    } else if (!_fase.isAnimating) {
      _fase.repeat(
        period: Duration(
          milliseconds: switch (widget.trazo) {
            TrazoCristal.anillo || TrazoCristal.avance => 1450,
            TrazoCristal.lista || TrazoCristal.tarjetas => 2150,
            TrazoCristal.ondas || TrazoCristal.marea => 4600,
            TrazoCristal.nado => 2200,
          },
        ),
      );
    }
  }

  @override
  void dispose() {
    _ciclo.dispose();
    _fase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.trazo == TrazoCristal.nado) {
      return SizedBox(
        width: widget.ancho,
        height: widget.alto,
        child: Center(child: SabaloNadando(fase: _fase, compacto: true)),
      );
    }
    final pintura = RepaintBoundary(
      child: CustomPaint(
        size: Size(widget.ancho, widget.alto),
        painter: _PintorCristal(widget.trazo, widget.color, _fase),
      ),
    );
    if (!widget.pez) return pintura;
    return Stack(
      alignment: Alignment.center,
      children: [
        pintura,
        Positioned(bottom: 9, child: SabaloNadando(fase: _fase)),
      ],
    );
  }
}

class _PintorCristal extends CustomPainter {
  _PintorCristal(this.trazo, this.color, this.fase) : super(repaint: fase);

  final TrazoCristal trazo;
  final Color color;
  final Animation<double> fase;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = fase.value;
    final centro = size.center(Offset.zero);
    final pintura = Paint()..strokeCap = StrokeCap.round;
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRect(rect);
    switch (trazo) {
      case TrazoCristal.anillo:
        final arco = rect.deflate(2);
        pintura
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: .13);
        canvas.drawOval(arco, pintura);
        pintura.shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 2,
          transform: GradientRotation(t * math.pi * 2),
          colors: [
            color.withValues(alpha: .04),
            color.withValues(alpha: .12),
            color,
            color.withValues(alpha: .04),
          ],
          stops: const [0, .62, .95, 1],
        ).createShader(arco);
        canvas.drawOval(arco, pintura);
      case TrazoCristal.ondas:
        for (var i = 0; i < 3; i++) {
          final paso = (t + i / 3) % 1;
          pintura
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = color.withValues(alpha: .36 * (1 - paso));
          canvas.drawOval(
            Rect.fromCenter(
              center: centro,
              width: size.width * (.26 + .72 * paso),
              height: size.height * (.18 + .78 * paso),
            ),
            pintura,
          );
        }
      case TrazoCristal.marea:
        for (var i = 0; i < 2; i++) {
          final onda = Path();
          for (double x = 0; x <= size.width; x += 2) {
            final y =
                centro.dy +
                i * 4 +
                math.sin((x / size.width + t) * math.pi * 2 + i) *
                    size.height *
                    .16;
            x == 0 ? onda.moveTo(x, y) : onda.lineTo(x, y);
          }
          pintura
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = color.withValues(alpha: i == 0 ? .66 : .25);
          canvas.drawPath(onda, pintura);
        }
      case TrazoCristal.tarjetas:
      case TrazoCristal.lista:
        final tarjeta = trazo == TrazoCristal.tarjetas;
        for (var i = 0; i < 3; i++) {
          final y = i * 29.0;
          final inicio = tarjeta ? 37.0 : 0.0;
          if (tarjeta) _bloque(canvas, pintura, Rect.fromLTWH(0, y, 28, 24), t);
          _bloque(
            canvas,
            pintura,
            Rect.fromLTWH(inicio, y + 2, (size.width - inicio) * .73, 7),
            t,
          );
          _bloque(
            canvas,
            pintura,
            Rect.fromLTWH(inicio, y + 14, (size.width - inicio) * .47, 6),
            t,
          );
        }
      case TrazoCristal.avance:
        _bloque(canvas, pintura, rect, t);
      case TrazoCristal.nado:
        break;
    }
    canvas.restore();
  }

  void _bloque(Canvas canvas, Paint pintura, Rect rect, double fase) {
    if (rect.isEmpty) return;
    final brillo = fase * 2.8 - 1.4;
    pintura.shader = LinearGradient(
      begin: Alignment(brillo - 1, 0),
      end: Alignment(brillo + 1, 0),
      colors: [
        color.withValues(alpha: .09),
        color.withValues(alpha: .31),
        color.withValues(alpha: .09),
      ],
    ).createShader(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(5)),
      pintura,
    );
  }

  @override
  bool shouldRepaint(_PintorCristal anterior) =>
      trazo != anterior.trazo ||
      color != anterior.color ||
      fase != anterior.fase;
}

class SabaloNadando extends StatelessWidget {
  const SabaloNadando({super.key, required this.fase, this.compacto = false});
  final Animation<double> fase;
  final bool compacto;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: fase,
    child: RepaintBoundary(
      child: LogoTharpon(
        formato: FormatoLogo.compacto,
        variante: VarianteLogo.fondoOscuro,
        ancho: compacto ? 42 : 84,
        alto: compacto ? 15 : 29,
      ),
    ),
    builder: (_, pez) {
      final angulo = fase.value * math.pi * 2;
      return Transform.translate(
        offset: Offset(
          math.sin(angulo) * (compacto ? 4 : 18),
          (math.cos(angulo) - 1) * (compacto ? 1.5 : 4),
        ),
        child: Transform.rotate(
          angle: math.sin(angulo) * .055,
          child: Transform(
            alignment: Alignment.centerRight,
            transform: Matrix4.skewY(math.sin(angulo * 2) * .035),
            child: pez,
          ),
        ),
      );
    },
  );
}

Widget transicionCristal(Widget child, Animation<double> animacion) =>
    FadeTransition(
      opacity: animacion,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .014),
          end: Offset.zero,
        ).animate(animacion),
        child: child,
      ),
    );

Future<T?> mostrarDialogoCristal<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showGeneralDialog<T>(
  context: context,
  useRootNavigator: false,
  barrierDismissible: true,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: Colors.black54,
  transitionDuration: MovimientoApp.duracion(context, MovimientoApp.dialogo),
  pageBuilder: (context, _, _) => SafeArea(child: builder(context)),
  transitionBuilder: (_, animacion, _, child) => transicionCristal(
    child,
    animacion.drive(CurveTween(curve: MovimientoApp.salida)),
  ),
);

class EntradaModulo extends StatelessWidget {
  const EntradaModulo({super.key, required this.modulo, required this.child});
  final Object modulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duracion = MovimientoApp.duracion(context, MovimientoApp.pantalla);
    return _EntradaModuloAnimada(
      modulo: modulo,
      duracion: duracion,
      child: child,
    );
  }
}

class _EntradaModuloAnimada extends StatefulWidget {
  const _EntradaModuloAnimada({
    required this.modulo,
    required this.duracion,
    required this.child,
  });
  final Object modulo;
  final Duration duracion;
  final Widget child;

  @override
  State<_EntradaModuloAnimada> createState() => _EntradaModuloAnimadaState();
}

class _EntradaModuloAnimadaState extends State<_EntradaModuloAnimada>
    with SingleTickerProviderStateMixin {
  late final _entrada = AnimationController(vsync: this, value: 1);
  late final _opacidad = _entrada.drive(
    CurveTween(curve: MovimientoApp.salida),
  );

  @override
  void didUpdateWidget(covariant _EntradaModuloAnimada anterior) {
    super.didUpdateWidget(anterior);
    if (widget.duracion == Duration.zero) {
      _entrada.value = 1;
    } else if (widget.modulo != anterior.modulo) {
      _entrada.duration = widget.duracion;
      _entrada.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entrada.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      transicionCristal(widget.child, _opacidad);
}
