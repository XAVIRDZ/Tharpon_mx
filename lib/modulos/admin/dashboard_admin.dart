import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/estado_operacion.dart';
import '../../nucleo/colores_app.dart';
import '../../nucleo/medidas_app.dart';
import 'repositorio_admin.dart';

class DashboardAdmin extends StatelessWidget {
  const DashboardAdmin({super.key, required this.repositorio});

  final RepositorioAdmin repositorio;

  @override
  Widget build(BuildContext context) => ConsultaCliente<ResumenAdmin>(
    cargar: repositorio.resumen,
    builder: (context, resumen, recargar) => RefreshIndicator(
      onRefresh: recargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(MedidasApp.margenPantalla),
        children: [
          Text(
            'Resumen de Tharpon MX',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: MedidasApp.medio),
          LayoutBuilder(
            builder: (context, constraints) {
              final ancho = constraints.maxWidth;
              final columnas = ancho >= 660
                  ? 4
                  : ancho >= 266
                  ? 2
                  : 1;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (titulo, icono, valor) in [
                    ('Total de productos', 'productos', resumen.productos),
                    ('Promociones activas', 'promociones', resumen.promociones),
                    ('Reportes pendientes', 'reportes', resumen.reportes),
                    ('Total de usuarios', 'usuarios', resumen.usuarios),
                  ])
                    SizedBox(
                      width: (ancho - (columnas - 1) * 10) / columnas,
                      child: _Indicador(
                        titulo: titulo,
                        icono: icono,
                        valor: valor,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: MedidasApp.amplio),
          Text(
            'Actividad de reportes',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: MedidasApp.medio),
          if (resumen.actividad.where((dia) => dia.reportes > 0).length >= 2)
            _Actividad(dias: resumen.actividad)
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
  });

  final String titulo, icono;
  final int valor;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: ColoresApp.seleccionado),
    ),
    child: Padding(
      padding: const EdgeInsets.all(12),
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
          Text(titulo),
          Text('$valor', style: Theme.of(context).textTheme.headlineSmall),
        ],
      ),
    ),
  );
}

class _Actividad extends StatelessWidget {
  const _Actividad({required this.dias});

  final List<ActividadAdmin> dias;

  @override
  Widget build(BuildContext context) {
    final maximo = dias.map((dia) => dia.reportes).reduce(math.max);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final dia in dias)
              Expanded(
                child: Semantics(
                  label:
                      '${dia.dia.day}/${dia.dia.month}, ${dia.reportes} reportes',
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      Text('${dia.reportes}'),
                      Container(
                        height: 84 * dia.reportes / maximo,
                        margin: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: ColoresApp.accion,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      Text('${dia.dia.day}'),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
