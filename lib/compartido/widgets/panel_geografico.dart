import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../servicios/servicio_geografico.dart';
import 'contenido_cliente.dart';
import 'controles_app.dart';
import 'estado_operacion.dart';

class EntornoGeo {
  EntornoGeo({RepositorioGeo? repositorio})
    : _http = repositorio == null ? http.Client() : null {
    if (repositorio != null) {
      repo = repositorio;
    } else {
      final cliente = ClienteGeo(_http!);
      final mareas = _https(const String.fromEnvironment('MAREAS_ENDPOINT'));
      repo = RepositorioGeo(
        cliente,
        mareas: mareas == null
            ? null
            : ProveedorMareasHttp(
                cliente,
                mareas,
                fuente: const String.fromEnvironment(
                  'MAREAS_FUENTE',
                  defaultValue: 'Proveedor de mareas configurado',
                ),
              ),
        pasarela: _https(const String.fromEnvironment('GEO_API_BASE')),
      );
    }
    clima = ValueNotifier(repo.clima(localidad.value));
    mar = ValueNotifier(repo.mar(costa.value));
    manejar(clima.value);
    manejar(mar.value);
    localidad.addListener(actualizarClima);
    costa.addListener(actualizarMar);
  }

  final http.Client? _http;
  static Uri? _https(String valor) {
    final uri = Uri.tryParse(valor);
    return uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty &&
            !uri.hasQuery &&
            !uri.hasFragment
        ? uri
        : null;
  }

  late final RepositorioGeo repo;
  final localidad = UbicacionManual();
  final costa = ValueNotifier(Localidad.carmen);
  late final ValueNotifier<Future<RespuestaGeo<PronosticoGeo>>> clima, mar;

  // Las pantallas consumen el error cuando se muestran.
  void manejar(Future<void> futuro) => futuro.ignore();

  void actualizarClima() {
    clima.value = repo.clima(localidad.value, renovar: true);
    manejar(clima.value);
  }

  void actualizarMar() {
    mar.value = repo.mar(costa.value, renovar: true);
    manejar(mar.value);
  }

  void dispose() {
    localidad.dispose();
    costa.dispose();
    clima.dispose();
    mar.dispose();
    _http?.close();
  }
}

class ConsultaGeo extends StatelessWidget {
  const ConsultaGeo({
    super.key,
    required this.consulta,
    required this.recargar,
    required this.builder,
    this.resumen = false,
  });
  final ValueNotifier<Future<RespuestaGeo<PronosticoGeo>>> consulta;
  final VoidCallback recargar;
  final Widget Function(RespuestaGeo<PronosticoGeo>) builder;
  final bool resumen;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: consulta,
    builder: (context, futuro, _) => FutureBuilder(
      future: futuro,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done && !estado.hasData) {
          return const CargaPez();
        }
        if (estado.hasError) {
          return resumen
              ? const EstadoOperacion(
                  tipo: TipoEstadoOperacion.error,
                  mensaje: 'Información no disponible',
                )
              : PanelEstadoApp(
                  tipo:
                      estado.error is ErrorProveedor ||
                          estado.error is FormatException
                      ? TipoEstadoOperacion.error
                      : TipoEstadoOperacion.desconexion,
                  mensaje: 'El pronóstico no está disponible.',
                  acciones: [
                    BotonSecundario(texto: 'Reintentar', alPulsar: recargar),
                  ],
                );
        }
        final datos = estado.requireData;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            _VigenciaGeo(
              key: ValueKey((datos.consultado, datos.desactualizado)),
              datos: datos,
            ),
            AparicionApp(child: builder(datos)),
          ],
        );
      },
    ),
  );
}

class _VigenciaGeo extends StatefulWidget {
  const _VigenciaGeo({super.key, required this.datos});
  final RespuestaGeo<PronosticoGeo> datos;

  @override
  State<_VigenciaGeo> createState() => _VigenciaGeoState();
}

class _VigenciaGeoState extends State<_VigenciaGeo> {
  Timer? _timer;
  late bool _vencido;

  @override
  void initState() {
    super.initState();
    final resta = widget.datos.consultado
        .add(const Duration(minutes: 15))
        .difference(DateTime.now());
    _vencido = widget.datos.desactualizado || resta <= Duration.zero;
    if (!_vencido) {
      _timer = Timer(resta, () => setState(() => _vencido = true));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _vencido
      ? const Text('Datos anteriores · Actualiza para consultar de nuevo')
      : const SizedBox.shrink();
}

Future<Localidad?> elegirLocalidad(
  BuildContext context,
  EntornoGeo entorno, {
  bool gps = true,
}) => abrirCliente<Localidad>(
  context,
  _SelectorLocalidad(entorno: entorno, gps: gps),
);

class _SelectorLocalidad extends StatefulWidget {
  const _SelectorLocalidad({required this.entorno, required this.gps});
  final EntornoGeo entorno;
  final bool gps;

  @override
  State<_SelectorLocalidad> createState() => _SelectorLocalidadState();
}

class _SelectorLocalidadState extends State<_SelectorLocalidad> {
  final _busqueda = TextEditingController();
  Future<List<Localidad>>? _resultado;
  String? _error;
  bool _localizando = false;

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  void _buscar() {
    final texto = _busqueda.text.trim();
    if (texto.length < 2) {
      setState(() => _error = 'Escribe al menos dos caracteres.');
      return;
    }
    final resultado = widget.entorno.repo.buscar(texto);
    setState(() {
      _error = null;
      _resultado = resultado;
    });
  }

  Future<void> _gps() async {
    setState(() => _localizando = true);
    try {
      final sitio = await widget.entorno.localidad.localizar();
      if (mounted) Navigator.pop(context, sitio);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is FormatException
              ? error.message
              : 'No se pudo obtener la ubicación.',
        );
      }
    } finally {
      if (mounted) setState(() => _localizando = false);
    }
  }

  @override
  Widget build(BuildContext context) => pantallaCliente(
    widget.gps ? 'Elegir localidad' : 'Elegir zona costera',
    FutureBuilder<List<Localidad>>(
      future: _resultado,
      builder: (context, estado) => ListaCliente(
        children: [
          TextField(
            controller: _busqueda,
            onSubmitted: (_) => _buscar(),
            decoration: const InputDecoration(labelText: 'Buscar localidad'),
          ),
          BotonPrincipal(texto: 'Buscar', alPulsar: _buscar),
          if (widget.gps)
            BotonSecundario(
              texto: _localizando ? 'Localizando…' : 'Usar mi ubicación',
              alPulsar: _localizando ? null : _gps,
            ),
          FichaCliente(
            titulo: 'Ciudad del Carmen',
            alAbrir: () => Navigator.pop(context, Localidad.carmen),
          ),
          if (_error case final error?) Text(error),
          if (estado.connectionState == ConnectionState.waiting &&
              !estado.hasData)
            const CargaPez(etiqueta: 'Buscando localidades…')
          else if (estado.hasError)
            const Text('No se pudo buscar. Vuelve a intentarlo.')
          else if (estado.hasData && estado.requireData.isEmpty)
            const Text('No se encontraron localidades.')
          else if (estado.hasData)
            for (final sitio in estado.requireData)
              FichaCliente(
                titulo: sitio.nombre,
                alAbrir: () => Navigator.pop(context, sitio),
              ),
        ],
      ),
    ),
  );
}

class GraficaGeo extends StatelessWidget {
  const GraficaGeo({
    super.key,
    required this.titulo,
    required this.pasos,
    required this.campo,
    required this.unidad,
    this.compacta = false,
  });
  final String titulo, campo, unidad;
  final List<PasoGeo> pasos;
  final bool compacta;

  @override
  Widget build(BuildContext context) {
    final valores = pasos.map((paso) => paso.numero(campo)).toList();
    final presentes = valores.whereType<double>().toList();
    if (presentes.isEmpty) {
      return TarjetaApp(child: Text('$titulo · Sin datos'));
    }
    final minimo = presentes.reduce(math.min);
    final maximo = presentes.reduce(math.max);
    if (compacta) {
      return Semantics(
        label:
            '$titulo, de ${medidaGeo(minimo, unidad, decimales: 1)} '
            'a ${medidaGeo(maximo, unidad, decimales: 1)}',
        child: SizedBox(
          height: 35,
          width: double.infinity,
          child: CustomPaint(
            painter: _TrazoGeo(
              valores,
              minimo,
              maximo,
              color: const Color(0xff9bddd7),
            ),
          ),
        ),
      );
    }
    return TarjetaApp(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(titulo, style: Theme.of(context).textTheme.titleMedium),
          Text(
            '${medidaGeo(minimo, unidad, decimales: 1)} – ${medidaGeo(maximo, unidad, decimales: 1)}',
          ),
          _SerieInteractiva(
            key: ValueKey((campo, pasos.first.hora)),
            pasos: pasos,
            valores: valores,
            minimo: minimo,
            maximo: maximo,
            unidad: unidad,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(horaGeo(pasos.first.hora)),
              Text(horaGeo(pasos.last.hora)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SerieInteractiva extends StatefulWidget {
  const _SerieInteractiva({
    super.key,
    required this.pasos,
    required this.valores,
    required this.minimo,
    required this.maximo,
    required this.unidad,
  });

  final List<PasoGeo> pasos;
  final List<double?> valores;
  final double minimo, maximo;
  final String unidad;

  @override
  State<_SerieInteractiva> createState() => _SerieInteractivaState();
}

class _SerieInteractivaState extends State<_SerieInteractiva> {
  int _indice = 0;

  @override
  Widget build(BuildContext context) {
    final valores = widget.valores;
    final indice = _indice.clamp(0, valores.length - 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 122,
          child: CustomPaint(
            painter: _TrazoGeo(
              valores,
              widget.minimo,
              widget.maximo,
              color: const Color(0xffa1ded8),
              cuadricula: true,
              seleccionado: indice,
            ),
          ),
        ),
        if (valores.length > 1)
          Slider(
            key: const ValueKey('hora_grafica'),
            value: indice.toDouble(),
            max: (valores.length - 1).toDouble(),
            divisions: valores.length - 1,
            onChanged: (valor) => setState(() => _indice = valor.round()),
            semanticFormatterCallback: (valor) =>
                horaGeo(widget.pasos[valor.round()].hora),
          ),
        Text(
          '${horaGeo(widget.pasos[indice].hora)} · '
          '${medidaGeo(valores[indice], widget.unidad, decimales: 1)}',
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _TrazoGeo extends CustomPainter {
  const _TrazoGeo(
    this.valores,
    this.minimo,
    this.maximo, {
    this.color = const Color(0xffe0e0e0),
    this.cuadricula = false,
    this.seleccionado,
  });
  final List<double?> valores;
  final double minimo, maximo;
  final Color color;
  final bool cuadricula;
  final int? seleccionado;

  @override
  void paint(Canvas canvas, Size size) {
    if (cuadricula) {
      final guia = Paint()..color = const Color(0x28ffffff);
      for (final nivel in [0.0, .25, .5, .75, 1.0]) {
        final y = size.height * nivel;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), guia);
      }
    }
    final rango = maximo - minimo;
    final pintura = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    Offset? anterior;
    for (var i = 0; i < valores.length; i++) {
      final valor = valores[i];
      if (valor == null) {
        anterior = null;
        continue;
      }
      final punto = Offset(
        i * size.width / math.max(1, valores.length - 1),
        size.height * (rango == 0 ? .5 : 1 - (valor - minimo) / rango),
      );
      if (anterior case final previo?) {
        if (cuadricula) {
          final area = Path()
            ..moveTo(previo.dx, size.height)
            ..lineTo(previo.dx, previo.dy)
            ..lineTo(punto.dx, punto.dy)
            ..lineTo(punto.dx, size.height)
            ..close();
          canvas.drawPath(
            area,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withValues(alpha: .32),
                  color.withValues(alpha: 0),
                ],
              ).createShader(Offset.zero & size),
          );
        }
        canvas.drawLine(previo, punto, pintura);
      }
      canvas.drawCircle(punto, 1.4, pintura);
      if (i == seleccionado) {
        canvas.drawCircle(punto, 5, Paint()..color = color);
      }
      anterior = punto;
    }
  }

  @override
  bool shouldRepaint(_TrazoGeo oldDelegate) =>
      oldDelegate.valores != valores ||
      oldDelegate.color != color ||
      oldDelegate.cuadricula != cuadricula ||
      oldDelegate.seleccionado != seleccionado;
}
