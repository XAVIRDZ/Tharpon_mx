import 'dart:async';

import 'package:flutter/material.dart';

import '../../compartido/servicios/repositorio_cliente.dart';
import '../../compartido/widgets/catalogo_cliente.dart';
import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/estado_operacion.dart';
import '../../nucleo/medidas_app.dart';

class PromocionesInicio extends StatelessWidget {
  const PromocionesInicio({
    super.key,
    required this.consulta,
    required this.repo,
    required this.alAbrir,
    required this.reintentar,
  });

  final Future<List<FilaCliente>> consulta;
  final RepositorioCliente? repo;
  final VoidCallback alAbrir, reintentar;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: MedidasApp.pequeno,
    children: [
      Text('Promociones', style: Theme.of(context).textTheme.titleLarge),
      FutureBuilder(
        future: consulta,
        builder: (context, estado) {
          if (estado.connectionState != ConnectionState.done &&
              !estado.hasData) {
            return const TarjetaApp(
              child: EstadoOperacion(
                tipo: TipoEstadoOperacion.carga,
                mensaje: 'Consultando promociones…',
              ),
            );
          }
          if (estado.hasError) {
            return TarjetaApp(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const EstadoOperacion(
                    tipo: TipoEstadoOperacion.error,
                    mensaje: 'No se pudieron cargar las promociones.',
                  ),
                  TextButton(
                    onPressed: reintentar,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }
          return _CarruselVigente(
            ofertas: estado.requireData,
            repo: repo,
            alAbrir: alAbrir,
          );
        },
      ),
      BotonSecundario(
        key: const Key('banner_promociones'),
        alPulsar: alAbrir,
        texto: 'Ver promociones',
      ),
    ],
  );
}

class _CarruselVigente extends StatefulWidget {
  const _CarruselVigente({
    required this.ofertas,
    required this.repo,
    required this.alAbrir,
  });

  final List<FilaCliente> ofertas;
  final RepositorioCliente? repo;
  final VoidCallback alAbrir;

  @override
  State<_CarruselVigente> createState() => _CarruselVigenteState();
}

class _CarruselVigenteState extends State<_CarruselVigente> {
  Timer? _fin;

  @override
  void initState() {
    super.initState();
    _programarFin();
  }

  @override
  void didUpdateWidget(covariant _CarruselVigente anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.ofertas != widget.ofertas) _programarFin();
  }

  @override
  void dispose() {
    _fin?.cancel();
    super.dispose();
  }

  void _programarFin() {
    _fin?.cancel();
    final ahora = DateTime.now();
    DateTime? proximoFin;
    for (final oferta in widget.ofertas) {
      if (!promocionVigente(oferta, ahora)) continue;
      final fin = DateTime.parse(oferta['fin'] as String);
      if (proximoFin == null || fin.isBefore(proximoFin)) proximoFin = fin;
    }
    if (proximoFin == null) return;
    _fin = Timer(
      proximoFin.difference(ahora) + const Duration(milliseconds: 1),
      () {
        setState(() {});
        _programarFin();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ahora = DateTime.now();
    final vigentes = widget.ofertas
        .where((fila) => promocionVigente(fila, ahora))
        .toList();
    if (vigentes.isEmpty) {
      return TarjetaApp(
        degradado: const LinearGradient(
          colors: [Color(0xff26373b), Color(0xff191919)],
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 23,
              backgroundColor: Color(0xff29363b),
              child: Icon(Icons.local_offer_outlined, color: Color(0xffb9e0e4)),
            ),
            const SizedBox(width: MedidasApp.medio),
            Expanded(
              child: Text(
                'No hay promociones vigentes.',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, limites) => SizedBox(
        height: MediaQuery.textScalerOf(context).scale(78) + 100,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: vigentes.length,
          separatorBuilder: (_, _) => const SizedBox(width: MedidasApp.medio),
          itemBuilder: (context, i) {
            final oferta = vigentes[i];
            final banner = oferta['banner_path'];
            final producto = oferta['productos'];
            final ruta = banner is String && banner.isNotEmpty
                ? banner
                : producto is FilaCliente
                ? rutasProducto(producto).firstOrNull
                : null;
            final repo = widget.repo;
            return SizedBox(
              width: (limites.maxWidth * (vigentes.length > 1 ? .86 : 1))
                  .clamp(0, 360)
                  .toDouble(),
              child: Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xff17232c), Color(0xff3d5156)],
                        ),
                      ),
                      child: Align(
                        alignment: Alignment(.8, -.65),
                        child: Icon(Icons.local_offer_outlined, size: 46),
                      ),
                    ),
                    if (repo != null && ruta != null)
                      ExcludeSemantics(
                        child: IgnorePointer(
                          child: FotoCliente(
                            key: ValueKey(ruta),
                            repo: repo,
                            ruta: ruta,
                          ),
                        ),
                      ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xfa101416)],
                          stops: [.18, .84],
                        ),
                      ),
                    ),
                    Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: widget.alAbrir,
                        child: Padding(
                          padding: const EdgeInsets.all(MedidasApp.normal),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: MedidasApp.pequeno,
                            children: [
                              Text(
                                dato(oferta, 'titulo'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                precioMx(oferta['precio_oferta']),
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(color: const Color(0xffc5eee7)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
