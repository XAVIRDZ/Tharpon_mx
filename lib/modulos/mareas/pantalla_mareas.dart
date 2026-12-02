import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../compartido/servicios/servicio_geografico.dart';
import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/estado_operacion.dart';

import '../../compartido/widgets/panel_geografico.dart';
import '../../compartido/widgets/portada_modulo.dart';
import '../../compartido/widgets/tarjeta_resumen.dart';

class PantallaMareas extends StatefulWidget {
  const PantallaMareas({super.key, required this.entorno});

  final EntornoGeo entorno;

  @override
  State<PantallaMareas> createState() => _PantallaMareasState();
}

class _PantallaMareasState extends State<PantallaMareas> {
  DateTime? _fecha;
  String? _hora;
  Future<(List<EventoMarea>, DateTime)>? _extremos;
  (Localidad, String)? _clave;

  String _dia(DateTime fecha) => fecha.toIso8601String().split('T').first;

  Future<void> _seleccionarFecha(DateTime fecha) async {
    final seleccion = await showDatePicker(
      context: context,
      initialDate: fecha,
      firstDate: DateTime(fecha.year - 1),
      lastDate: DateTime(fecha.year + 1, 12, 31),
      helpText: 'Fecha de consulta',
    );
    if (mounted && seleccion != null) {
      setState(() {
        _fecha = seleccion;
        _hora = null;
      });
    }
  }

  void _actualizar() {
    setState(() => _clave = null);
    widget.entorno.actualizarMar();
  }

  Future<void> _abrirFuente(String url) async {
    final abierto = await launchUrl(Uri.parse(url));
    if (mounted && !abierto) {
      avisoCliente(context, 'No se pudo abrir la fuente.');
    }
  }

  Widget _referencias(DateTime fecha) => TarjetaApp(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const EncabezadoApp(titulo: 'Estación Ciudad del Carmen'),
        const Text(
          'SEMAR publica predicciones y registros de radar. El SMN de la UNAM muestra nivel observado. Consulta cada fuente para conocer su horario y nivel de referencia.',
        ),
        TextButton.icon(
          onPressed: () => _abrirFuente(
            'https://oceanografia.semar.gob.mx/Templates/grafnum_cdcarmen.html',
          ),
          icon: const Icon(Icons.open_in_new),
          label: const Text('Predicción SEMAR · CARM1501'),
        ),
        if (fecha.year == 2026)
          TextButton.icon(
            onPressed: () => _abrirFuente(
              'https://oceanografia.semar.gob.mx/telems/tablas_num/GOLFO/numerico_2026/CARME_26.pdf#page=${fecha.month}',
            ),
            icon: const Icon(Icons.table_chart_outlined),
            label: const Text('Tabla SEMAR del mes seleccionado'),
          ),
        TextButton.icon(
          onPressed: () => _abrirFuente(
            'https://www.mareografico.unam.mx/estaciones/?estacion=5',
          ),
          icon: const Icon(Icons.open_in_new),
          label: const Text('Nivel observado · SMN UNAM'),
        ),
      ],
    ),
  );

  Widget _prediccion(Localidad costa, DateTime dia) {
    final proveedor = widget.entorno.repo.mareas;
    if (proveedor == null) {
      return _tarjetasMarea(const []);
    }
    final fecha = _dia(dia);
    final clave = (costa, fecha);
    if (_clave != clave) {
      _clave = clave;
      _extremos = proveedor
          .extremos(costa, fecha)
          .then((datos) => (datos, DateTime.now()));
      _extremos?.ignore();
    }
    return FutureBuilder(
      future: _extremos,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done) {
          return const CargaPez(etiqueta: 'Consultando marea de estación…');
        }
        if (estado.hasError) {
          return PanelEstadoApp(
            tipo: TipoEstadoOperacion.error,
            mensaje: 'El pronóstico de marea de estación no está disponible.',
            acciones: [
              BotonSecundario(
                texto: 'Reintentar',
                alPulsar: () => setState(() => _clave = null),
              ),
            ],
          );
        }
        final (eventos, consultado) = estado.requireData;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            _tarjetasMarea(eventos),
            Text(
              '${proveedor.fuente} · ${fechaLocal(consultado.toIso8601String())} ${horaGeo(consultado.toIso8601String())} (dispositivo)',
            ),
          ],
        );
      },
    );
  }

  Widget _tarjetasMarea(List<EventoMarea> eventos) => LayoutBuilder(
    builder: (context, limites) {
      final ancho = limites.maxWidth;
      final columnas = ancho >= MediaQuery.textScalerOf(context).scale(270)
          ? 2
          : 1;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (pleamar, titulo, icono) in [
            (true, 'Pleamar', Icons.arrow_upward_rounded),
            (false, 'Bajamar', Icons.arrow_downward_rounded),
          ])
            SizedBox(
              width: (ancho - (columnas - 1) * 8) / columnas,
              child: _extremo(
                titulo,
                icono,
                eventos.where((evento) => evento.pleamar == pleamar),
              ),
            ),
        ],
      );
    },
  );

  String _horaEvento(EventoMarea evento) {
    final civil = evento.horaCivil;
    final desplazamiento = civil == null
        ? null
        : RegExp(r'(Z|[+-]\d{2}:\d{2})$').firstMatch(civil)?.group(1);
    return desplazamiento == null
        ? '${horaGeo(evento.hora.toUtc().toIso8601String())} UTC'
        : '${horaGeo(civil!)} ${desplazamiento == 'Z' ? 'UTC' : desplazamiento}';
  }

  Widget _extremo(
    String titulo,
    IconData icono,
    Iterable<EventoMarea> eventos,
  ) => TarjetaResumen(
    etiqueta: titulo,
    icono: icono,
    child: eventos.isEmpty
        ? const Text('Sin eventos informados')
        : Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              for (final evento in eventos)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medidaGeo(evento.alturaMetros, ' m', decimales: 2),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(_horaEvento(evento)),
                  ],
                ),
            ],
          ),
  );

  Widget _modelo(RespuestaGeo<PronosticoGeo> respuesta, DateTime dia) {
    final datos = respuesta.datos;
    final fecha = _dia(dia);
    final horas = datos.horas.where((p) => diaGeo(p.hora) == fecha).toList();
    final esActual = diaGeo(datos.actual.hora) == fecha;
    final seleccion = horas.where((paso) => paso.hora == _hora).firstOrNull;
    final muestra = seleccion ?? (esActual ? datos.actual : horas.firstOrNull);
    final direccion = muestra?.numero('wave_direction');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        GraficaGeo(
          titulo: 'Nivel del mar modelado · MSL',
          pasos: horas,
          campo: 'sea_level_height_msl',
          unidad: ' m',
        ),
        const Text(
          'Nivel respecto al nivel medio global del mar. Cerca de la costa puede diferir del mareógrafo local.',
        ),
        EncabezadoApp(
          titulo: esActual && seleccion == null
              ? 'Oleaje actual'
              : 'Oleaje por hora',
          descripcion: muestra == null
              ? null
              : '${horaGeo(muestra.hora)} · ${datos.zona}',
        ),
        if (horas.isNotEmpty)
          TarjetaApp(
            child: DropdownButtonFormField<String>(
              key: ValueKey((fecha, datos.zona, seleccion?.hora)),
              initialValue: seleccion?.hora,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Hora del pronóstico',
              ),
              items: [
                for (final paso in horas)
                  DropdownMenuItem(
                    value: paso.hora,
                    child: Text(horaGeo(paso.hora)),
                  ),
              ],
              onChanged: (hora) => setState(() => _hora = hora),
            ),
          ),
        if (muestra != null)
          LayoutBuilder(
            builder: (context, limites) {
              final ancho = limites.maxWidth;
              final columnas =
                  ancho >= MediaQuery.textScalerOf(context).scale(300) ? 3 : 1;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (etiqueta, icono, valor) in [
                    (
                      'Altura',
                      Icons.waves,
                      medidaGeo(
                        muestra.numero('wave_height'),
                        ' m',
                        decimales: 2,
                      ),
                    ),
                    (
                      'Dirección de origen',
                      Icons.explore_outlined,
                      rumboViento(muestra.numero('wave_direction')),
                    ),
                    (
                      'Período',
                      Icons.timelapse,
                      medidaGeo(
                        muestra.numero('wave_period'),
                        ' s',
                        decimales: 1,
                      ),
                    ),
                  ])
                    SizedBox(
                      width: (ancho - (columnas - 1) * 8) / columnas,
                      child: TarjetaResumen(
                        etiqueta: etiqueta,
                        icono: icono,
                        child: Row(
                          spacing: 6,
                          children: [
                            if (icono == Icons.explore_outlined &&
                                direccion != null)
                              ExcludeSemantics(
                                child: AnimatedRotation(
                                  turns: direccion / 360,
                                  duration:
                                      MediaQuery.disableAnimationsOf(context)
                                      ? Duration.zero
                                      : const Duration(milliseconds: 220),
                                  child: const Icon(Icons.navigation, size: 16),
                                ),
                              ),
                            Flexible(child: Text(valor)),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        GraficaGeo(
          titulo: 'Altura del oleaje',
          pasos: horas,
          campo: 'wave_height',
          unidad: ' m',
        ),
        ApartadoCliente(
          titulo: 'Ver gráfica de período del oleaje',
          children: [
            GraficaGeo(
              titulo: 'Período del oleaje',
              pasos: horas,
              campo: 'wave_period',
              unidad: ' s',
            ),
          ],
        ),
        Text('Open-Meteo Marine · horas del pronóstico en ${datos.zona}.'),
        Text(
          'Última consulta: ${fechaLocal(respuesta.consultado.toLocal().toIso8601String())} ${horaGeo(respuesta.consultado.toLocal().toIso8601String())} (dispositivo).',
        ),
        TextButton(
          onPressed: () =>
              _abrirFuente('https://open-meteo.com/en/docs/marine-weather-api'),
          child: const Text('Fuente Open-Meteo Marine · CC BY 4.0'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.entorno.costa,
    builder: (context, costa, _) {
      final hoy = costa == Localidad.carmen
          ? DateTime.now().toUtc().subtract(const Duration(hours: 6))
          : DateTime.now();
      final fecha = _fecha ?? DateUtils.dateOnly(hoy);
      return ListaCliente(
        children: [
          PortadaModulo(
            titulo: 'Mareas',
            descripcion: costa.nombre,
            icono: Icons.waves,
            accion: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                BotonSecundario(
                  texto: 'Elegir zona costera',
                  alPulsar: () async {
                    final lugar = await elegirLocalidad(
                      context,
                      widget.entorno,
                      gps: false,
                    );
                    if (!mounted || lugar == null) return;
                    setState(() {
                      _fecha = null;
                      _hora = null;
                    });
                    widget.entorno.costa.value = lugar;
                  },
                ),
                IconButton(
                  tooltip: 'Actualizar condiciones marítimas',
                  onPressed: _actualizar,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          TarjetaApp(
            child: OutlinedButton.icon(
              onPressed: () => _seleccionarFecha(fecha),
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text('Fecha · ${fechaLocal(fecha.toIso8601String())}'),
            ),
          ),
          const EncabezadoApp(titulo: 'Predicción de marea de estación'),
          _prediccion(costa, fecha),
          if (costa == Localidad.carmen) _referencias(fecha),
          ConsultaGeo(
            key: ValueKey(costa),
            consulta: widget.entorno.mar,
            recargar: _actualizar,
            builder: (datos) => _modelo(datos, fecha),
          ),
        ],
      );
    },
  );
}
