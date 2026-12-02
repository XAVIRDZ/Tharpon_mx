import 'dart:async';

import 'package:flutter/material.dart';

import '../../compartido/servicios/repositorio_cliente.dart';
import '../../compartido/widgets/catalogo_cliente.dart';
import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/estado_operacion.dart';
import '../../compartido/widgets/movimiento_cristal.dart';
import 'contacto_comercial.dart';
import '../../compartido/widgets/portada_modulo.dart';

class PantallaEquipamiento extends StatefulWidget {
  const PantallaEquipamiento({
    super.key,
    this.mostrarPromociones = false,
    this.repo,
    this.revision = 0,
    this.especieRelacionada,
  });
  final bool mostrarPromociones;
  final int revision;
  final RepositorioCliente? repo;
  final FilaCliente? especieRelacionada;

  @override
  State<PantallaEquipamiento> createState() => PantallaEquipamientoState();
}

class PantallaEquipamientoState extends State<PantallaEquipamiento> {
  late bool _ofertas = widget.mostrarPromociones;

  bool volverAlCatalogo() {
    if (!_ofertas) return false;
    setState(() => _ofertas = false);
    return true;
  }

  late final repo = widget.repo!;
  int _revision = 0;
  Timer? _vencimiento;
  Future<List<FilaCliente>>? _consultaOfertas;

  @override
  void dispose() {
    _vencimiento?.cancel();
    super.dispose();
  }

  void _programarVencimiento(List<FilaCliente> ofertas) {
    _vencimiento?.cancel();
    final ahora = DateTime.now();
    final fechas =
        ofertas
            .where((fila) => promocionVigente(fila, ahora))
            .map((fila) => DateTime.parse(fila['fin'] as String))
            .toList()
          ..sort();
    if (fechas.isEmpty) return;
    _vencimiento = Timer(
      fechas.first.difference(ahora) + const Duration(milliseconds: 1),
      () {
        if (!mounted) return;
        setState(() {});
        _programarVencimiento(ofertas);
      },
    );
  }

  Future<List<FilaCliente>> _obtenerOfertas() async {
    final nueva = _consultaOfertas == null;
    final consulta = _consultaOfertas ??= repo.promociones();
    try {
      final ofertas = await consulta;
      if (nueva && mounted && identical(_consultaOfertas, consulta)) {
        _programarVencimiento(ofertas);
      }
      return ofertas;
    } catch (_) {
      if (identical(_consultaOfertas, consulta)) _consultaOfertas = null;
      rethrow;
    }
  }

  void _invalidarOfertas() {
    _vencimiento?.cancel();
    _consultaOfertas = null;
    _revision++;
  }

  Future<void> _recargarOfertas() async {
    setState(_invalidarOfertas);
    await _obtenerOfertas().then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
  }

  @override
  void didUpdateWidget(covariant PantallaEquipamiento oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) _invalidarOfertas();
    if (oldWidget.mostrarPromociones != widget.mostrarPromociones) {
      _ofertas = widget.mostrarPromociones;
    }
    if (widget.especieRelacionada != null) _ofertas = false;
  }

  void _contacto(
    ConsultaComercial tipo, {
    FilaCliente? producto,
    Object? precio,
    String? tituloPromocion,
  }) {
    abrirCliente<void>(
      context,
      pantallaCliente(
        'Vista previa de contacto',
        ConsultaCliente<FilaCliente?>(
          cargar: repo.configuracionTienda,
          builder: (context, tienda, _) => ContactoComercial(
            telefono: tienda?['whatsapp_activo'] == true
                ? (tienda?['whatsapp'] as String?)
                : null,
            mensaje: mensajeComercial(
              tipo,
              nombre: tituloPromocion ?? producto?['nombre'] as String?,
              modelo: producto?['modelo'] as String?,
              referencia: producto?['sku'] as String?,
              precio: precio == null ? null : precioMx(precio),
              comercio: tienda?['nombre'] as String? ?? 'Tharpon MX',
              predeterminado: tienda?['whatsapp_mensaje'] as String?,
            ),
          ),
        ),
      ),
    );
  }

  Widget _foto(String ruta) => FotoCliente(repo: repo, ruta: ruta);

  void _detalle(FilaCliente producto, {FilaCliente? promocion}) {
    if (promocion != null && !promocionVigente(promocion, DateTime.now())) {
      avisoCliente(context, 'La promoción ya no está vigente.');
      _recargarOfertas();
      return;
    }
    final nombre = dato(producto, 'nombre');
    final precio = producto['precio'];
    final oferta = promocion?['precio_oferta'];
    final banner = promocion?['banner_path'] as String?;
    abrirCliente<void>(
      context,
      DetalleCliente(
        titulo: promocion == null ? nombre : dato(promocion, 'titulo'),
        icono: Icons.inventory_2_outlined,
        fotos: [
          if (banner != null && banner.isNotEmpty) _foto(banner),
          for (final ruta in rutasProducto(producto)) _foto(ruta),
        ],
        children: [
          TarjetaApp(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                if (promocion != null) Text(nombre),
                Text(
                  precioMx(oferta ?? precio),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (oferta != null) Text('Antes ${precioMx(precio)}'),
                if (promocion != null)
                  Text(
                    'Vigencia: ${fechaLocal(dato(promocion, 'inicio'))} – ${fechaLocal(dato(promocion, 'fin'))}',
                  ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Chip(label: Text(disponibilidad(producto))),
                ),
              ],
            ),
          ),
          for (final (campo, etiqueta) in [
            ('marca', 'Marca'),
            ('modelo', 'Modelo'),
          ])
            if (dato(producto, campo).isNotEmpty)
              FichaCliente(titulo: etiqueta, subtitulo: dato(producto, campo)),
          if (dato(producto, 'descripcion').isNotEmpty)
            TarjetaApp(child: TextoResumen(dato(producto, 'descripcion'))),
          FilledButton.icon(
            icon: const IconoWhatsApp(),
            label: Text(
              promocion == null
                  ? 'Consultar por WhatsApp'
                  : 'Consultar oferta por WhatsApp',
            ),
            onPressed: () {
              if (promocion != null &&
                  !promocionVigente(promocion, DateTime.now())) {
                avisoCliente(context, 'La promoción ya no está vigente.');
                return;
              }
              _contacto(
                promocion == null
                    ? ConsultaComercial.producto
                    : ConsultaComercial.promocion,
                producto: producto,
                precio: promocion == null ? precio : oferta,
                tituloPromocion: promocion?['titulo'] as String?,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _promociones({
    required bool carrusel,
  }) => ConsultaCliente<List<FilaCliente>>(
    key: ValueKey((carrusel, _revision)),
    cargar: _obtenerOfertas,
    builder: (context, filas, recargar) {
      final vigentes = filas
          .where((f) => promocionVigente(f, DateTime.now()))
          .toList();
      Widget tarjeta(FilaCliente fila) {
        final producto = FilaCliente.from(fila['productos'] as Map);
        final banner = fila['banner_path'] as String?;
        final ruta = banner == null || banner.isEmpty
            ? rutasProducto(producto).firstOrNull
            : banner;
        return TarjetaVisualCliente(
          titulo: dato(fila, 'titulo'),
          icono: Icons.local_offer_outlined,
          subtitulo:
              '${precioMx(fila['precio_oferta'])} · ${disponibilidad(producto)}',
          foto: ruta == null ? null : _foto(ruta),
          alAbrir: () => _detalle(producto, promocion: fila),
        );
      }

      if (carrusel) {
        if (vigentes.isEmpty) {
          return const Center(child: Text('Sin promociones vigentes'));
        }
        return LayoutBuilder(
          builder: (context, limites) => ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: vigentes.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, indice) => SizedBox(
              width: limites.maxWidth * (vigentes.length == 1 ? 1 : .88),
              child: tarjeta(vigentes[indice]),
            ),
          ),
        );
      }
      return ListaCliente(
        actualizar: _recargarOfertas,
        children: [
          BotonSecundario(
            texto: 'Volver al catálogo',
            alPulsar: () => setState(() => _ofertas = false),
          ),
          const PortadaModulo(
            titulo: 'Todas las promociones',
            icono: Icons.local_offer_outlined,
            foto: 'assets/inicio/senuelos-accesorios.jpg',
          ),
          TextButton(
            onPressed: _recargarOfertas,
            child: const Text('Actualizar'),
          ),
          if (vigentes.isEmpty)
            const PanelEstadoApp(
              tipo: TipoEstadoOperacion.vacio,
              mensaje: 'No hay promociones vigentes.',
            ),
          ...vigentes.map(tarjeta),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    if (widget.repo == null) {
      return Center(
        child: Text(
          widget.mostrarPromociones
              ? 'Las promociones aún no están disponibles en la app.'
              : 'Equipamiento Tarpon',
        ),
      );
    }
    return EntradaModulo(
      modulo: _ofertas,
      child: IndexedStack(
        index: _ofertas ? 1 : 0,
        children: [
          TickerMode(
            enabled: !_ofertas,
            child: CatalogoCliente(
              repo: repo,
              tipo: TipoCatalogo.equipo,
              abrirProducto: _detalle,
              revision: widget.revision,
              especieRelacionada: widget.especieRelacionada,
              actualizarCabecera: widget.especieRelacionada == null
                  ? _recargarOfertas
                  : null,
              cabecera: [
                if (widget.especieRelacionada == null) ...[
                  const EncabezadoApp(titulo: 'Promociones'),
                  SizedBox(
                    height: 156 + MediaQuery.textScalerOf(context).scale(100),
                    child: _promociones(carrusel: true),
                  ),
                  BotonSecundario(
                    texto: 'Ver todas las promociones',
                    alPulsar: () => setState(() {
                      _ofertas = true;
                      _invalidarOfertas();
                    }),
                  ),
                  OutlinedButton.icon(
                    icon: const IconoWhatsApp(),
                    label: const Text('Contacto comercial'),
                    onPressed: () => _contacto(ConsultaComercial.general),
                  ),
                ],
              ],
            ),
          ),
          if (_ofertas)
            _promociones(carrusel: false)
          else
            const SizedBox.shrink(),
        ],
      ),
    );
  }
}
