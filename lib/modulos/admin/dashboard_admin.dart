import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/estado_operacion.dart';
import '../../compartido/widgets/portada_modulo.dart';
import '../../nucleo/colores_app.dart';
import '../../nucleo/medidas_app.dart';
import 'repositorio_admin.dart';

class DashboardAdmin extends StatelessWidget {
  const DashboardAdmin({super.key, required this.repositorio});

  final RepositorioAdmin repositorio;
  static const portada = PortadaModulo(
    titulo: 'Panel administrativo',
    descripcion: 'Resumen de Tharpon MX',
    icono: Icons.insights_outlined,
  );

  @override
  Widget build(BuildContext context) => ConsultaCliente<ResumenAdmin>(
    cargar: repositorio.resumen,
    cabecera: portada,
    builder: (context, resumen, recargar) => RefreshIndicator(
      onRefresh: recargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(MedidasApp.margenPantalla),
        children: [
          portada,
          const SizedBox(height: MedidasApp.medio),
          const EncabezadoApp(titulo: 'Resumen operativo'),
          const SizedBox(height: MedidasApp.medio),
          LayoutBuilder(
            builder: (context, constraints) {
              final ancho = constraints.maxWidth;
              final escala = MediaQuery.textScalerOf(context);
              final columnas = ancho >= escala.scale(660)
                  ? 4
                  : ancho >= escala.scale(266)
                  ? 2
                  : 1;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (titulo, icono, valor, luz) in [
                    (
                      'Total de productos',
                      'productos',
                      resumen.productos,
                      const Color(0x65516a70),
                    ),
                    (
                      'Promociones activas',
                      'promociones',
                      resumen.promociones,
                      const Color(0x65557062),
                    ),
                    (
                      'Reportes pendientes',
                      'reportes',
                      resumen.reportes,
                      const Color(0x656b5f51),
                    ),
                    (
                      'Total de usuarios',
                      'usuarios',
                      resumen.usuarios,
                      const Color(0x65515d75),
                    ),
                  ])
                    SizedBox(
                      width: (ancho - (columnas - 1) * 10) / columnas,
                      child: AparicionApp(
                        child: _Indicador(
                          titulo: titulo,
                          icono: icono,
                          valor: valor,
                          luz: luz,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: MedidasApp.amplio),
          const EncabezadoApp(
            titulo: 'Actividad de reportes',
            descripcion: 'Últimos 7 días',
          ),
          const SizedBox(height: MedidasApp.medio),
          if (resumen.actividad.where((dia) => dia.reportes > 0).length >= 2)
            AparicionApp(child: _Actividad(dias: resumen.actividad))
          else
            const EstadoOperacion(
              tipo: TipoEstadoOperacion.vacio,
              mensaje: 'Aún no hay actividad en suficientes días para mostrar una gráfica.',
            ),
        ],
      ),
    ),
  );
}

class _Indicador extends StatelessWidget {
  const _Indicador({
    required this.titulo,
    required this.icono,
    required this.valor,
    required this.luz,
  });

  final String titulo, icono;
  final int valor;
  final Color luz;

  @override
  Widget build(BuildContext context) => TarjetaApp(
    radio: MedidasApp.radioEstado,
    degradado: LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [luz, const Color(0x22191f22)],
    ),
    relleno: const EdgeInsets.all(MedidasApp.medio),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: ColoresApp.accionSecundaria,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: SvgPicture.asset('assets/admin/$icono.svg'),
          ),
        ),
        const SizedBox(height: 8),
        Text('$valor', style: Theme.of(context).textTheme.headlineMedium),
        Text(titulo, style: Theme.of(context).textTheme.bodyMedium),
      ],
    ),
  );
}

class _Actividad extends StatelessWidget {
  const _Actividad({required this.dias});

  final List<ActividadAdmin> dias;

  @override
  Widget build(BuildContext context) {
    final maximo = dias.map((dia) => dia.reportes).reduce(math.max);
    final total = dias.fold<int>(0, (total, dia) => total + dia.reportes);
    return TarjetaApp(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: MedidasApp.medio,
        children: [
          Text(
            '$total reportes recibidos',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final dia in dias)
                Expanded(
                  child: Semantics(
                    label:
                        '${dia.dia.day}/${dia.dia.month}, ${dia.reportes} reportes',
                    excludeSemantics: true,
                    child: Tooltip(
                      message:
                          '${dia.dia.day}/${dia.dia.month} · ${dia.reportes} reportes',
                      excludeFromSemantics: true,
                      child: Column(
                        children: [
                          Text('${dia.reportes}'),
                          TweenAnimationBuilder<double>(
                            tween: Tween(
                              begin: 0,
                              end: maximo == 0 ? 0 : 84 * dia.reportes / maximo,
                            ),
                            duration: MovimientoApp.duracion(
                              context,
                              MovimientoApp.pantalla,
                            ),
                            curve: MovimientoApp.salida,
                            builder: (_, altura, barra) =>
                                SizedBox(height: altura, child: barra),
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xffd9ecef),
                                    Color(0xff56737c),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          Text(
                            '${dia.dia.day}',
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
