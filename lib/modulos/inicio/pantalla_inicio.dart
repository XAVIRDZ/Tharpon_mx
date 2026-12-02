import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../compartido/servicios/repositorio_cliente.dart';
import '../../compartido/servicios/servicio_geografico.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/estado_operacion.dart';
import '../../compartido/widgets/panel_geografico.dart';
import '../../compartido/widgets/tarjeta_resumen.dart';
import '../../nucleo/medidas_app.dart';
import '../../nucleo/modulo_app.dart';
import '../mapa/pantalla_mapa.dart';
import 'promociones_inicio.dart';
import 'visuales_inicio.dart';

class PantallaInicio extends StatefulWidget {
  const PantallaInicio({
    super.key,
    required this.onAbrirModulo,
    required this.onAbrirPromociones,
    required this.entorno,
    required this.puntos,
    this.actualizarPuntos,
    this.repo,
    this.visible = true,
  });

  final ValueChanged<ModuloApp> onAbrirModulo;
  final VoidCallback onAbrirPromociones;
  final EntornoGeo entorno;
  final Future<void> Function()? actualizarPuntos;
  final ValueNotifier<Future<List<FilaCliente>>> puntos;
  final RepositorioCliente? repo;
  final bool visible;

  @override
  State<PantallaInicio> createState() => _PantallaInicioState();
}

class _PantallaInicioState extends State<PantallaInicio> {
  late Future<List<FilaCliente>> _promociones = _consultarPromociones();

  Future<List<FilaCliente>> _consultarPromociones() =>
      (widget.repo?.promociones() ?? Future.value(<FilaCliente>[]))..ignore();

  @override
  void didUpdateWidget(covariant PantallaInicio anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.repo != widget.repo || (!anterior.visible && widget.visible)) {
      _promociones = _consultarPromociones();
    }
  }

  Future<void> _actualizar() async {
    widget.entorno.actualizarClima();
    widget.entorno.actualizarMar();
    setState(() => _promociones = _consultarPromociones());
    await Future.wait<Object?>([
      widget.entorno.clima.value,
      widget.entorno.mar.value,
      _promociones,
      if (widget.actualizarPuntos case final actualizar?) actualizar(),
    ]).then<void>((_) {}, onError: (Object _, StackTrace _) {});
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: RefreshIndicator(
      onRefresh: _actualizar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          EntradaInicio(
            orden: 0,
            child: ValueListenableBuilder(
              valueListenable: widget.entorno.localidad,
              builder: (context, localidad, _) => EncabezadoApp(
                titulo: '¡Buena pesca!',
                descripcion: localidad.nombre,
                destacado: true,
              ),
            ),
          ),
          const SizedBox(height: MedidasApp.interiorTarjeta),
          EntradaInicio(orden: 1, child: _condiciones()),
          const SizedBox(height: MedidasApp.amplio),
          EntradaInicio(orden: 2, child: _equipo(context)),
          const SizedBox(height: MedidasApp.amplio),
          EntradaInicio(orden: 3, child: _mapa(context)),
          const SizedBox(height: MedidasApp.amplio),
          EntradaInicio(
            orden: 4,
            child: PromocionesInicio(
              consulta: _promociones,
              repo: widget.repo,
              alAbrir: widget.onAbrirPromociones,
              reintentar: () => setState(() {
                _promociones = _consultarPromociones();
              }),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _condiciones() => LayoutBuilder(
    builder: (context, limites) {
      final clima = TarjetaResumen(
        key: const Key('banner_clima'),
        etiqueta: 'CLIMA',
        icono: Icons.air,
        accion: 'Ver pronóstico',
        altoMinimo: 198,
        degradado: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xb8355365), Color(0x5c20272c), Color(0x76191919)],
        ),
        alPulsar: () => widget.onAbrirModulo(ModuloApp.clima),
        child: ConsultaGeo(
          consulta: widget.entorno.clima,
          recargar: widget.entorno.actualizarClima,
          resumen: true,
          builder: (dato) => _clima(context, dato.datos.actual),
        ),
      );
      final mareas = TarjetaResumen(
        key: const Key('banner_mareas'),
        etiqueta: 'MAR Y MAREAS',
        icono: Icons.waves,
        accion: 'Ver mareas',
        altoMinimo: 198,
        degradado: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xb8294c50), Color(0x5c20292a), Color(0x76191919)],
        ),
        alPulsar: () => widget.onAbrirModulo(ModuloApp.mareas),
        child: ConsultaGeo(
          consulta: widget.entorno.mar,
          recargar: widget.entorno.actualizarMar,
          resumen: true,
          builder: (dato) => _mar(context, dato.datos),
        ),
      );
      final dosColumnas =
          (limites.maxWidth - MedidasApp.medio) / 2 >=
          MediaQuery.textScalerOf(context).scale(150);
      if (!dosColumnas) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: MedidasApp.medio,
          children: [clima, mareas],
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: MedidasApp.medio,
          children: [
            Expanded(child: clima),
            Expanded(child: mareas),
          ],
        ),
      );
    },
  );

  Widget _clima(BuildContext context, PasoGeo actual) {
    final texto = Theme.of(context).textTheme;
    final codigo = actual.numero('weather_code');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              medidaGeo(actual.numero('temperature_2m'), '°'),
              style: texto.displaySmall,
            ),
            IconoClimaInicio(codigo: codigo, dia: actual.numero('is_day') != 0),
          ],
        ),
        Text(condicionGeo(codigo), style: texto.bodySmall),
        Text(
          'Viento ${medidaGeo(actual.numero('wind_speed_10m'), ' km/h')}',
          style: texto.labelMedium,
        ),
      ],
    );
  }

  Widget _mar(BuildContext context, PronosticoGeo datos) {
    final texto = Theme.of(context).textTheme;
    final altura = datos.actual.numero('wave_height');
    const campo = 'sea_level_height_msl';
    final pasos = datos.siguientes;
    final haySerie =
        pasos.where((paso) => paso.numero(campo) != null).length >= 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text('Oleaje', style: texto.labelMedium),
        Text(
          altura == null ? 'Sin datos' : medidaGeo(altura, ' m', decimales: 1),
          style: texto.headlineSmall,
        ),
        if (haySerie) ...[
          Text('Nivel medio del mar', style: texto.labelMedium),
          GraficaGeo(
            compacta: true,
            titulo: 'Nivel medio del mar, próximas 24 horas',
            pasos: pasos,
            campo: campo,
            unidad: ' m',
          ),
        ] else
          Text('Sin serie de nivel del mar', style: texto.bodySmall),
      ],
    );
  }

  Widget _equipo(BuildContext context) => Column(
    key: const Key('banner_equipo'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: MedidasApp.pequeno,
    children: [
      Text(
        'Equipo para tu salida',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      BannerEquipoInicio(
        titulo: 'Cañas y carretes',
        recurso: 'assets/inicio/canas-carretes.jpg',
        alAbrir: () => widget.onAbrirModulo(ModuloApp.equipo),
      ),
      BannerEquipoInicio(
        titulo: 'Señuelos y accesorios',
        recurso: 'assets/inicio/senuelos-accesorios.jpg',
        alAbrir: () => widget.onAbrirModulo(ModuloApp.equipo),
      ),
    ],
  );

  Widget _mapa(BuildContext context) => TarjetaResumen(
    key: const Key('banner_mapa'),
    etiqueta: 'MAPA',
    icono: Icons.map_outlined,
    accion: 'Explorar mapa',
    alPulsar: () => widget.onAbrirModulo(ModuloApp.mapa),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: MedidasApp.pequeno,
      children: [
        Text(
          'Encuentra tu próximo punto',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        ValueListenableBuilder(
          valueListenable: widget.puntos,
          builder: (context, futuro, _) => FutureBuilder(
            future: futuro,
            builder: (context, estado) {
              final puntos = estado.data ?? const <FilaCliente>[];
              final (tipo, mensaje) = switch (estado) {
                AsyncSnapshot(
                  connectionState: ConnectionState.waiting,
                  hasData: false,
                ) =>
                  (TipoEstadoOperacion.carga, 'Consultando puntos…'),
                AsyncSnapshot(hasError: true) => (
                  TipoEstadoOperacion.error,
                  'Puntos no disponibles',
                ),
                _ when puntos.isNotEmpty => (
                  null,
                  '${puntos.length} puntos publicados',
                ),
                _ => (TipoEstadoOperacion.vacio, 'Sin puntos publicados'),
              };
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: MedidasApp.pequeno,
                children: [
                  ValueListenableBuilder(
                    valueListenable: widget.entorno.localidad,
                    builder: (context, localidad, _) => VistaPreviaMapa(
                      centro: LatLng(localidad.latitud, localidad.longitud),
                      puntos: puntos,
                      teselas: widget.repo != null,
                    ),
                  ),
                  TransicionEstado(
                    child: tipo == null
                        ? Text(mensaje, key: ValueKey(mensaje))
                        : EstadoOperacion(
                            key: ValueKey(tipo),
                            tipo: tipo,
                            mensaje: mensaje,
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}
