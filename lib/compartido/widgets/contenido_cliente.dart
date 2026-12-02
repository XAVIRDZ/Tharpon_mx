import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:http/http.dart' show ClientException;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../servicios/repositorio_cliente.dart';
import '../servicios/limite_consulta.dart';
import '../../nucleo/medidas_app.dart';
import 'controles_app.dart';
import 'cristal_app.dart';
import 'estado_operacion.dart';
import 'portada_modulo.dart';
import 'retroceso_app.dart';
import 'movimiento_cristal.dart';

import 'package:url_launcher/url_launcher.dart';

String dato(FilaCliente fila, String campo) => fila[campo]?.toString() ?? '';
String fechaLocal(String fecha) {
  final local = DateTime.tryParse(fecha)?.toLocal();
  return local == null ? '' : '${local.day}/${local.month}/${local.year}';
}

bool coincideBusqueda(Iterable<String> valores, String busqueda) => valores.any(
  (valor) => valor.toLowerCase().contains(busqueda.trim().toLowerCase()),
);

void avisoCliente(BuildContext context, String mensaje, {bool exito = false}) =>
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: exito
            ? EstadoOperacion(tipo: TipoEstadoOperacion.exito, mensaje: mensaje)
            : Text(mensaje),
      ),
    );

Widget pantallaCliente(String titulo, Widget body) => Scaffold(
  appBar: AppBar(
    title: Text(titulo),
    flexibleSpace: SuperficieCristal.encabezado,
  ),
  body: SafeArea(top: false, child: body),
);

Future<T?> abrirCliente<T>(BuildContext context, Widget pantalla) =>
    Navigator.of(context).push<T>(
      PageRouteBuilder<T>(
        pageBuilder: (_, _, _) => pantalla,
        transitionDuration: MovimientoApp.duracion(
          context,
          MovimientoApp.pantalla,
        ),
        reverseTransitionDuration: MovimientoApp.duracion(
          context,
          MovimientoApp.dialogo,
        ),
        transitionsBuilder: (_, animacion, _, child) => transicionCristal(
          child,
          animacion.drive(CurveTween(curve: MovimientoApp.salida)),
        ),
      ),
    );

class TextoResumen extends StatefulWidget {
  const TextoResumen(this.texto, {super.key, this.palabras = 48});
  final String texto;
  final int palabras;

  @override
  State<TextoResumen> createState() => _TextoResumenState();
}

class _TextoResumenState extends State<TextoResumen> {
  bool _completo = false;

  @override
  Widget build(BuildContext context) {
    final tokens = RegExp(r'\S+')
        .allMatches(widget.texto)
        .take(widget.palabras + 1)
        .toList();
    final largo = tokens.length > widget.palabras;
    final texto = largo && !_completo
        ? '${widget.texto.substring(0, tokens[widget.palabras - 1].end)}…'
        : widget.texto;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: MovimientoApp.duracion(context, MovimientoApp.dialogo),
          alignment: Alignment.topLeft,
          child: SelectableText(texto),
        ),
        if (largo)
          TextButton(
            onPressed: () => setState(() => _completo = !_completo),
            child: Text(_completo ? 'Ver menos' : 'Ver más'),
          ),
      ],
    );
  }
}

class ApartadoCliente extends StatelessWidget {
  const ApartadoCliente({
    super.key,
    required this.titulo,
    required this.children,
  });
  final String titulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => TarjetaApp(
    child: ExpansionTile(
      tilePadding: EdgeInsets.zero,
      expansionAnimationStyle: AnimationStyle(
        duration: MovimientoApp.duracion(context, MovimientoApp.dialogo),
        curve: MovimientoApp.salida,
      ),
      title: Text(titulo),
      children: children,
    ),
  );
}

Widget referenciaCliente(String entrada) {
  final uri = Uri.tryParse(entrada.trim());
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return SelectableText(entrada);
  }
  final host = uri.host.replaceFirst('www.', '');
  final institucion = switch (host) {
    'gob.mx' => 'Gobierno de México',
    'simec.conanp.gob.mx' || 'conanp.gob.mx' => 'CONANP',
    'inegi.org.mx' => 'INEGI',
    'scielo.org.mx' => 'SciELO México',
    'abm.ojs.inecol.mx' => 'Acta Botanica Mexicana',
    'commons.wikimedia.org' => 'Wikimedia Commons',
    'doi.org' => 'Publicación científica',
    'gbif.org' => 'Registro GBIF',
    _ => host,
  };
  return Builder(
    builder: (context) => Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        icon: const Icon(Icons.open_in_new, size: 16),
        label: Text(
          '$institucion · ${uri.pathSegments.where((p) => p.isNotEmpty).lastOrNull ?? "Consultar fuente"}',
        ),
        onPressed: () async {
          try {
            if (await launchUrl(uri)) return;
          } catch (_) {
            // El estado de error se presenta en el mismo contexto.
          }
          if (context.mounted) {
            avisoCliente(context, 'No se pudo abrir la fuente.');
          }
        },
      ),
    ),
  );
}

class ConsultaCliente<T> extends StatefulWidget {
  const ConsultaCliente({
    super.key,
    required this.cargar,
    required this.builder,
    this.cabecera,
    this.revision = 0,
  });
  final Future<T> Function() cargar;
  final Widget Function(BuildContext, T, Future<void> Function()) builder;
  final int revision;
  final Widget? cabecera;

  @override
  State<ConsultaCliente<T>> createState() => _ConsultaClienteState<T>();
}

class _ConsultaClienteState<T> extends State<ConsultaCliente<T>> {
  late Future<T> _consulta = consultaAcotada(widget.cargar);
  Future<void>? _recarga;
  @override
  void didUpdateWidget(covariant ConsultaCliente<T> anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.revision != widget.revision) {
      _recarga = null;
      _consulta = consultaAcotada(widget.cargar);
    }
  }

  Future<void> _recargar() {
    if (_recarga case final activa?) return activa;
    final consulta = consultaAcotada(widget.cargar);
    setState(() {
      _consulta = consulta;
    });
    // FutureBuilder presenta el fallo, incluso cuando la consulta viene de un gesto.
    return _recarga = consulta
        .then<void>((_) {}, onError: (Object _, StackTrace _) {})
        .whenComplete(() {
          if (identical(_consulta, consulta)) _recarga = null;
        });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _consulta,
    builder: (context, estado) {
      if (estado.connectionState != ConnectionState.done && !estado.hasData) {
        return const AparicionApp(
          child: Center(
            child: Padding(padding: EdgeInsets.all(22), child: CargaPez()),
          ),
        );
      }
      if (estado.hasError) {
        final error = estado.error;
        return ListView(
          padding: const EdgeInsets.all(22),
          children: [
            ?widget.cabecera,
            PanelEstadoApp(
              tipo:
                  error is ClientException ||
                      error is AuthRetryableFetchException
                  ? TipoEstadoOperacion.desconexion
                  : TipoEstadoOperacion.error,
              mensaje: error is TimeoutException
                  ? 'La consulta tardó demasiado. Inténtalo de nuevo.'
                  : 'No se pudo cargar la información.',
              acciones: [
                BotonSecundario(texto: 'Reintentar', alPulsar: _recargar),
              ],
            ),
          ],
        );
      }
      return AparicionApp(
        child: widget.builder(context, estado.data as T, _recargar),
      );
    },
  );
}

class ListaCliente extends StatelessWidget {
  const ListaCliente({super.key, required this.children, this.actualizar});
  final List<Widget> children;
  final Future<void> Function()? actualizar;

  @override
  Widget build(BuildContext context) {
    final recargar = actualizar;
    final lista = ListView.separated(
      physics: recargar == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(MedidasApp.margenPantalla),
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(height: MedidasApp.medio),
      itemBuilder: (_, i) => children[i],
    );
    return recargar == null
        ? lista
        : RefreshIndicator(onRefresh: recargar, child: lista);
  }
}

class FichaCliente extends StatelessWidget {
  const FichaCliente({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.foto,
    this.icono,
    this.alAbrir,
    this.accion,
  });
  final String titulo;
  final String? subtitulo;
  final Widget? foto, accion;
  final IconData? icono;
  final VoidCallback? alAbrir;

  @override
  Widget build(BuildContext context) => TarjetaApp(
    relleno: EdgeInsets.zero,
    child: ListTile(
      title: Text(titulo),
      subtitle: subtitulo == null ? null : Text(subtitulo!),
      leading: foto != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(MedidasApp.radioControl),
              child: SizedBox.square(dimension: 54, child: foto),
            )
          : icono == null
          ? null
          : SelloModulo(icono: icono!),
      trailing:
          accion ?? (alAbrir == null ? null : const Icon(Icons.chevron_right)),
      onTap: alAbrir,
    ),
  );
}

class TarjetaVisualCliente extends StatelessWidget {
  const TarjetaVisualCliente({
    super.key,
    required this.titulo,
    required this.icono,
    required this.alAbrir,
    this.foto,
    this.subtitulo,
    this.accion,
    this.alturaFoto = 126,
  });

  final String titulo;
  final String? subtitulo;
  final IconData icono;
  final Widget? foto, accion;
  final VoidCallback alAbrir;
  final double alturaFoto;

  @override
  Widget build(BuildContext context) => TarjetaApp(
    relleno: EdgeInsets.zero,
    alPulsar: alAbrir,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: alturaFoto,
          child:
              foto ??
              DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0x62496b73), Color(0x20202428)],
                  ),
                ),
                child: Center(child: SelloModulo(icono: icono)),
              ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            spacing: 6,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (subtitulo case final texto? when texto.isNotEmpty)
                      Text(texto, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              accion ?? const Icon(Icons.chevron_right_rounded, size: 18),
            ],
          ),
        ),
      ],
    ),
  );
}

Future<Uint8List?> seleccionarFotografia() async {
  final archivo = await ImagePicker().pickImage(source: ImageSource.gallery);
  if (archivo == null) return null;
  if (await archivo.length() > 5242880) {
    throw const FormatException('La fotografía debe pesar hasta 5 MB.');
  }
  final datos = await archivo.readAsBytes();
  if (formatoFoto(datos) == null) {
    throw const FormatException(
      'Selecciona una imagen JPG, PNG o WebP válida.',
    );
  }
  try {
    final codec = await ui.instantiateImageCodec(datos, targetWidth: 256);
    try {
      (await codec.getNextFrame()).image.dispose();
    } finally {
      codec.dispose();
    }
  } catch (_) {
    throw const FormatException(
      'No se pudo leer la fotografía. Elige otro archivo.',
    );
  }
  return datos;
}

class FotoCliente extends StatefulWidget {
  const FotoCliente({
    super.key,
    required this.repo,
    required this.ruta,
    this.personal = false,
    this.alternativa,
  });
  final RepositorioCliente repo;
  final String ruta;
  final bool personal;
  final Widget? alternativa;
  @override
  State<FotoCliente> createState() => _FotoClienteState();
}

class _FotoClienteState extends State<FotoCliente> {
  static const _fotosLocales = {
    'asset:contenido/laguna_terminos/fotos_mapa/isla-aguada.jpg',
  };
  bool get _esLocal => !widget.personal && _fotosLocales.contains(widget.ruta);
  late Future<String> _url = _firmar(false);
  bool _reintentado = false;
  NetworkImage? _imagenPersonal;

  @override
  void dispose() {
    final imagen = _imagenPersonal;
    if (imagen != null) unawaited(imagen.evict());
    super.dispose();
  }

  Future<String> _firmar(bool renovar) => consultaAcotada(
    () => widget.repo.firmar(
      widget.ruta,
      personal: widget.personal,
      renovar: renovar,
    ),
  );

  @override
  void didUpdateWidget(covariant FotoCliente oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ruta != widget.ruta ||
        oldWidget.repo != widget.repo ||
        oldWidget.personal != widget.personal) {
      final imagen = _imagenPersonal;
      if (imagen != null) unawaited(imagen.evict());
      _imagenPersonal = null;
      _reintentado = false;
      if (!_esLocal) _url = _firmar(false);
    }
  }

  void _renovar() {
    _reintentado = true;
    final url = _firmar(true);
    setState(() {
      _url = url;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_esLocal) {
      return Image.asset(
        widget.ruta.substring('asset:'.length),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallo(reintentar: false),
      );
    }
    return FutureBuilder<String>(
      future: _url,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done && !estado.hasData) {
          return widget.alternativa ??
              const Center(child: Icon(Icons.image_outlined));
        }
        if (estado.hasError) return _fallo();
        final imagen = NetworkImage(estado.requireData);
        if (widget.personal && _imagenPersonal != imagen) {
          final anterior = _imagenPersonal;
          if (anterior != null) unawaited(anterior.evict());
          _imagenPersonal = imagen;
        }
        return Image(
          image: imagen,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) {
            if (!_reintentado) {
              final url = _url;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && identical(_url, url) && !_reintentado) {
                  _renovar();
                }
              });
            }
            return _fallo();
          },
        );
      },
    );
  }

  Widget _fallo({bool reintentar = true}) =>
      widget.alternativa ??
      Center(
        child: IconButton(
          tooltip: 'Reintentar imagen',
          onPressed: reintentar ? _renovar : null,
          icon: const Icon(Icons.broken_image_outlined),
        ),
      );
}

class EditorCliente extends StatefulWidget {
  const EditorCliente({
    super.key,
    required this.titulo,
    required this.campos,
    required this.guardar,
    this.foto = false,
    this.complemento,
    this.cambiosAdicionales = false,
  });
  final String titulo;
  final List<({String etiqueta, String inicial, bool requerido, int lineas})>
  campos;
  final Future<void> Function(List<String>, Uint8List?, VoidCallback) guardar;
  final bool foto;
  final Widget? complemento;
  final bool cambiosAdicionales;

  @override
  State<EditorCliente> createState() => _EditorClienteState();
}

class _EditorClienteState extends State<EditorCliente> {
  final _formulario = GlobalKey<FormState>();
  late final _campos = widget.campos
      .map((c) => TextEditingController(text: c.inicial))
      .toList();
  Uint8List? _foto;
  bool _ocupado = false;
  bool _guardandoFoto = false;
  bool _transferida = false;
  String? _error;

  @override
  void dispose() {
    for (final campo in _campos) {
      campo.dispose();
    }
    super.dispose();
  }

  Future<void> _seleccionar() async {
    setState(() => _ocupado = true);
    try {
      final bytes = await seleccionarFotografia();
      if (bytes == null) return;
      if (mounted) {
        setState(() {
          _foto = bytes;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is FormatException
              ? error.message
              : 'No se pudo seleccionar la fotografía.',
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _guardar() async {
    if (_ocupado || !_formulario.currentState!.validate()) return;
    setState(() {
      _ocupado = true;
      _error = null;
      _guardandoFoto = _foto != null;
      _transferida = false;
    });
    try {
      await widget.guardar(
        _campos.map((c) => c.text.trim()).toList(),
        _foto,
        () {
          if (mounted) setState(() => _transferida = true);
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is FormatException
              ? error.message
              : 'No se pudo guardar. Intenta de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => pantallaCliente(
    widget.titulo,
    ProtegerEdicion(
      ocupado: _ocupado,
      cambios:
          widget.cambiosAdicionales ||
          _foto != null ||
          _campos.indexed.any(
            (campo) => campo.$2.text != widget.campos[campo.$1].inicial,
          ),
      child: Form(
        key: _formulario,
        child: ListaCliente(
          children: [
            PortadaModulo(titulo: widget.titulo, icono: Icons.edit_note),
            TarjetaApp(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: MedidasApp.medio,
                children: [
                  ?widget.complemento,
                  for (var i = 0; i < widget.campos.length; i++)
                    TextFormField(
                      controller: _campos[i],
                      enabled: !_ocupado,
                      onChanged: (_) => setState(() {}),
                      maxLines: widget.campos[i].lineas,
                      decoration: InputDecoration(
                        labelText: widget.campos[i].etiqueta,
                      ),
                      validator: (valor) =>
                          widget.campos[i].requerido &&
                              (valor?.trim().isEmpty ?? true)
                          ? 'Completa este campo.'
                          : null,
                    ),
                ],
              ),
            ),
            if (widget.foto) ...[
              TarjetaApp(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: MedidasApp.medio,
                  children: [
                    const EncabezadoApp(titulo: 'Fotografía'),
                    if (_foto case final foto?)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          MedidasApp.radioControl,
                        ),
                        child: SizedBox(
                          height: 160,
                          child: Image.memory(foto, fit: BoxFit.cover),
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: _ocupado ? null : _seleccionar,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: const Text('Seleccionar fotografía'),
                    ),
                  ],
                ),
              ),
            ],
            if (_error case final error?)
              EstadoOperacion(tipo: TipoEstadoOperacion.error, mensaje: error),
            if (_ocupado && _guardandoFoto)
              ProgresoImagenCristal(transferida: _transferida)
            else if (_ocupado)
              const EstadoOperacion(
                tipo: TipoEstadoOperacion.carga,
                mensaje: 'Procesando…',
              ),
            BotonPrincipal(
              texto: 'Guardar',
              icono: Icons.check_rounded,
              alPulsar: _ocupado ? null : _guardar,
            ),
          ],
        ),
      ),
    ),
  );
}

({String etiqueta, String inicial, bool requerido, int lineas}) campoCliente(
  String etiqueta, {
  String inicial = '',
  bool requerido = false,
  int lineas = 1,
}) => (
  etiqueta: etiqueta,
  inicial: inicial,
  requerido: requerido,
  lineas: lineas,
);
