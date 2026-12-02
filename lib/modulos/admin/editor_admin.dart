import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/estado_operacion.dart';
import '../../compartido/widgets/portada_modulo.dart';
import '../../nucleo/medidas_app.dart';
import '../mapa/pantalla_mapa.dart' show validarPublicacionMapa;
import 'modulos_admin.dart';
import 'repositorio_admin.dart';
import 'vinculos_admin.dart';
import '../../compartido/widgets/retroceso_app.dart';

class EditorAdmin extends StatefulWidget {
  const EditorAdmin({
    super.key,
    required this.modulo,
    required this.repo,
    this.fila,
  });

  final ModuloAdmin modulo;
  final RepositorioAdmin repo;
  final FilaAdmin? fila;

  @override
  State<EditorAdmin> createState() => _EditorAdminState();
}

class _EditorAdminState extends State<EditorAdmin> {
  final _formulario = GlobalKey<FormState>();
  final _valores = <String, Object?>{};
  final _editados = <String>{};

  void _cambio(CampoGestion campo, String? valor) {
    final distinto = (valor ?? '') != (_inicial(campo) ?? '');
    if (distinto == _editados.contains(campo.clave)) return;
    setState(() {
      if (distinto) {
        _editados.add(campo.clave);
      } else {
        _editados.remove(campo.clave);
      }
    });
  }

  bool _ocupado = false;
  String? _error;
  Uint8List? _foto;
  bool _seleccionando = false;
  bool _transferida = false;
  late final _catalogo = widget.repo.catalogoVisual();

  Future<void> _elegirFoto() async {
    setState(() {
      _seleccionando = true;
      _error = null;
    });
    try {
      final foto = await seleccionarFotografia();
      if (mounted && foto != null) setState(() => _foto = foto);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is FormatException
              ? error.message
              : 'No se pudo abrir la galería. Vuelve a intentarlo.',
        );
      }
    } finally {
      if (mounted) setState(() => _seleccionando = false);
    }
  }

  Widget _fotografia(String columna) {
    final anterior = widget.fila?[columna] as String?;
    return TarjetaApp(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: MedidasApp.medio,
        children: [
          const EncabezadoApp(titulo: 'Fotografía principal'),
          if (_foto != null || (anterior?.isNotEmpty ?? false))
            ClipRRect(
              borderRadius: BorderRadius.circular(MedidasApp.radioControl),
              child: SizedBox(
                height: 150,
                child: switch (_foto) {
                  final foto? => Image.memory(
                    foto,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Center(
                      child: Text('No se pudo previsualizar la imagen.'),
                    ),
                  ),
                  null => FotoCliente(repo: _catalogo, ruta: anterior!),
                },
              ),
            ),
          OutlinedButton.icon(
            onPressed: _ocupado || _seleccionando ? null : _elegirFoto,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(
              _foto != null || anterior != null
                  ? 'Cambiar fotografía'
                  : 'Seleccionar fotografía',
            ),
          ),
          if (_foto != null)
            TextButton(
              onPressed: _ocupado || _seleccionando
                  ? null
                  : () => setState(() => _foto = null),
              child: const Text('Cancelar selección'),
            ),
        ],
      ),
    );
  }

  static final _precio = RegExp(r'^\d{1,10}([.,]\d{1,2})?$');
  static final _fecha = RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$');

  String _fechaLocal(DateTime fecha) =>
      fecha.toLocal().toIso8601String().substring(0, 16).replaceFirst('T', ' ');

  DateTime? _parsearFecha(String texto) {
    if (!_fecha.hasMatch(texto)) return null;
    final fecha = DateTime.tryParse(texto);
    return fecha != null && _fechaLocal(fecha) == texto ? fecha : null;
  }

  String? _validar(CampoGestion campo, String? entrada) {
    final valor = entrada?.trim() ?? '';
    if (valor.isEmpty) return campo.obligatorio ? 'Campo obligatorio.' : null;
    switch (campo.tipo) {
      case TipoCampoAdmin.entero:
      case TipoCampoAdmin.positivo:
        final numero = int.tryParse(valor);
        final minimo = campo.tipo == TipoCampoAdmin.positivo ? 0 : -2147483648;
        if (numero == null || numero < minimo || numero > 2147483647) {
          return 'Ingresa un entero válido.';
        }
      case TipoCampoAdmin.precio:
        if (!_precio.hasMatch(valor)) {
          return 'Ingresa un importe con hasta dos decimales.';
        }
      case TipoCampoAdmin.latitud:
      case TipoCampoAdmin.longitud:
        final limite = campo.tipo == TipoCampoAdmin.latitud ? 90 : 180;
        final numero = double.tryParse(valor.replaceAll(',', '.'));
        if (numero == null || !numero.isFinite || numero.abs() > limite) {
          return 'Ingresa un valor entre -$limite y $limite.';
        }
      case TipoCampoAdmin.fecha:
        if (_parsearFecha(valor) == null) {
          return 'Usa AAAA-MM-DD HH:MM en hora local.';
        }
      default:
        break;
    }
    return null;
  }

  String? _inicial(CampoGestion campo) {
    final dato = widget.fila?[campo.clave]?.toString() ?? campo.inicial;
    if (dato == null || campo.tipo != TipoCampoAdmin.fecha) return dato;
    final fecha = DateTime.tryParse(dato);
    return fecha == null ? dato : _fechaLocal(fecha);
  }

  Object? _convertir(CampoGestion campo, String? texto) {
    final valor = texto?.trim() ?? '';
    if (valor.isEmpty) return null;
    return switch (campo.tipo) {
      TipoCampoAdmin.entero || TipoCampoAdmin.positivo => int.parse(valor),
      TipoCampoAdmin.precio => valor.replaceAll(',', '.'),
      TipoCampoAdmin.latitud ||
      TipoCampoAdmin.longitud => double.parse(valor.replaceAll(',', '.')),
      TipoCampoAdmin.fecha =>
        valor == _inicial(campo) && widget.fila?[campo.clave] != null
            ? widget.fila![campo.clave]
            : _parsearFecha(valor)!.toUtc().toIso8601String(),
      _ => valor,
    };
  }

  Future<void> _guardar({bool? publicar}) async {
    final formulario = _formulario.currentState!;
    if (_ocupado || _seleccionando || !formulario.validate()) return;
    formulario.save();
    if (widget.modulo == ModuloAdmin.puntos &&
        (publicar ?? widget.fila?['publicado']) == true) {
      final error = validarPublicacionMapa(_valores);
      if (error != null) {
        setState(() => _error = error);
        return;
      }
    }
    if (widget.modulo == ModuloAdmin.promociones &&
        !DateTime.parse(_valores['fin'] as String)
            .isAfter(DateTime.parse(_valores['inicio'] as String))) {
      setState(() => _error = 'El fin debe ser posterior al inicio.');
      return;
    }
    setState(() {
      _error = null;
      _ocupado = true;
      _transferida = false;
    });
    try {
      final datos = {..._valores, 'publicado': ?publicar};
      final id = widget.fila?['id'] as String?;
      if (_foto case final foto?) {
        await widget.repo.guardarConFoto(
          widget.modulo,
          datos,
          foto,
          id: id,
          fotoAnterior: widget.fila?[widget.modulo.columnaFoto] as String?,
          alTransferir: () {
            if (mounted) setState(() => _transferida = true);
          },
        );
      } else {
        await widget.repo.guardar(widget.modulo, datos, id: id);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = mensajeGestion(error);
          _ocupado = false;
        });
      }
    }
  }

  Widget _campo(CampoGestion campo, List<FilaAdmin> opciones) {
    final inicial = _inicial(campo);
    if (campo.tipo == TipoCampoAdmin.referencia ||
        campo.tipo == TipoCampoAdmin.estado) {
      final elementos = campo.tipo == TipoCampoAdmin.estado
          ? {
              for (final estado in EstadoReporte.values)
                estado.valor: estado.etiqueta,
            }
          : {
              for (final opcion in opciones)
                opcion['id'] as String: opcion['nombre'] as String,
            };
      return DropdownButtonFormField<String>(
        initialValue: elementos.containsKey(inicial) ? inicial : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: campo.etiqueta),
        items: [
          for (final MapEntry(:key, :value) in elementos.entries)
            DropdownMenuItem(
              value: key,
              child: Text(value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: _ocupado || elementos.isEmpty
            ? null
            : (valor) => _cambio(campo, valor),
        validator: (valor) => _validar(campo, valor),
        onSaved: (valor) => _valores[campo.clave] = valor,
      );
    }
    return TextFormField(
      initialValue: inicial,
      enabled: !_ocupado,
      onChanged: (valor) => _cambio(campo, valor),
      maxLines: campo.tipo == TipoCampoAdmin.largo ? 4 : 1,
      keyboardType: switch (campo.tipo) {
        TipoCampoAdmin.entero => const TextInputType.numberWithOptions(
          signed: true,
        ),
        TipoCampoAdmin.positivo => TextInputType.number,
        TipoCampoAdmin.precio => const TextInputType.numberWithOptions(
          decimal: true,
        ),
        TipoCampoAdmin.latitud || TipoCampoAdmin.longitud =>
          const TextInputType.numberWithOptions(decimal: true, signed: true),
        _ => null,
      },
      decoration: InputDecoration(
        labelText: campo.etiqueta,
        hintText: campo.tipo == TipoCampoAdmin.fecha
            ? 'AAAA-MM-DD HH:MM (hora local)'
            : null,
      ),
      validator: (valor) => _validar(campo, valor),
      onSaved: (valor) => _valores[campo.clave] = _convertir(campo, valor),
    );
  }

  Widget _formularioCon(List<FilaAdmin> opciones, ReferenciaAdmin? referencia) {
    final fila = widget.fila;
    final disponible = referencia == null || opciones.isNotEmpty;
    final modulo = widget.modulo;
    final grupos = switch (modulo) {
      ModuloAdmin.productos => [
        (
          'Identidad del producto',
          ['nombre', 'categoria_id', 'marca', 'modelo', 'sku'],
        ),
        ('Precio e inventario', ['precio', 'existencias']),
        ('Descripción', ['descripcion']),
      ],
      ModuloAdmin.promociones => [
        ('Oferta', ['titulo', 'producto_id', 'precio_oferta']),
        ('Vigencia y orden', ['inicio', 'fin', 'orden']),
      ],
      ModuloAdmin.especies => [
        ('Identificación', ['nombre', 'nombre_cientifico']),
        (
          'Hábitat y recomendaciones',
          ['habitat', 'descripcion', 'recomendaciones'],
        ),
      ],
      ModuloAdmin.puntos => [
        ('Punto de pesca', ['nombre', 'descripcion']),
        ('Coordenadas', ['latitud', 'longitud']),
      ],
      ModuloAdmin.consejos => [
        ('Clasificación', ['titulo', 'categoria_id']),
        ('Contenido del consejo', ['resumen', 'contenido']),
      ],
      ModuloAdmin.reportes => [
        ('Respuesta y estado', ['estado', 'respuesta']),
      ],
      _ => [
        (modulo.titulo, modulo.campos.map((campo) => campo.clave).toList()),
      ],
    };
    return ProtegerEdicion(
      cambios: _editados.isNotEmpty || _foto != null,
      ocupado: _ocupado || _seleccionando,
      child: Form(
        key: _formulario,
        child: ListaCliente(
          children: [
            PortadaModulo(
              titulo: fila == null
                  ? 'Nuevo registro'
                  : textoRegistro(modulo, fila),
              icono: modulo.icono,
              descripcion: modulo == ModuloAdmin.reportes && fila != null
                  ? fechaLocal(dato(fila, 'creado_en'))
                  : modulo.titulo,
            ),
            if (modulo == ModuloAdmin.reportes && fila != null)
              TarjetaApp(child: TextoResumen(dato(fila, 'descripcion'))),
            for (final (titulo, claves) in grupos)
              TarjetaApp(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: MedidasApp.medio,
                  children: [
                    EncabezadoApp(titulo: titulo),
                    for (final campo in modulo.campos)
                      if (claves.contains(campo.clave)) _campo(campo, opciones),
                  ],
                ),
              ),
            if (modulo.columnaFoto case final columna?) _fotografia(columna),
            if (!disponible)
              const EstadoOperacion(
                tipo: TipoEstadoOperacion.vacio,
                mensaje: 'Crea primero el registro que necesitas asociar.',
              ),
            if (_error case final error?)
              EstadoOperacion(tipo: TipoEstadoOperacion.error, mensaje: error),
            if (_ocupado && _foto != null)
              ProgresoImagenCristal(transferida: _transferida)
            else if (_ocupado || _seleccionando)
              CargaPez(
                etiqueta: _seleccionando
                    ? 'Abriendo galería…'
                    : 'Guardando registro…',
              )
            else if (modulo.publicable)
              OverflowBar(
                spacing: 8,
                children: [
                  BotonPrincipal(
                    texto: 'Publicar',
                    icono: Icons.publish_rounded,
                    alPulsar: disponible
                        ? () => _guardar(publicar: true)
                        : null,
                  ),
                  BotonSecundario(
                    texto: 'Guardar borrador',
                    alPulsar: disponible
                        ? () => _guardar(publicar: false)
                        : null,
                  ),
                ],
              )
            else
              BotonPrincipal(texto: 'Guardar respuesta', alPulsar: _guardar),
            if (fila != null && modulo == ModuloAdmin.productos)
              FichaCliente(
                titulo: 'Fotografías',
                icono: Icons.photo_library_outlined,
                alAbrir: _ocupado
                    ? null
                    : () => abrirCliente<void>(
                        context,
                        VinculosAdmin(
                          repo: widget.repo,
                          modulo: modulo,
                          fila: fila,
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final modulo = widget.modulo;
    final referencia = modulo.campos
        .map((campo) => campo.referencia)
        .nonNulls
        .firstOrNull;
    return pantallaCliente(
      '${widget.fila == null ? "Crear" : "Editar"} · ${modulo.titulo}',
      referencia == null
          ? _formularioCon(const [], null)
          : ConsultaCliente<List<FilaAdmin>>(
              cargar: () => widget.repo.opciones(referencia),
              builder: (_, opciones, _) => _formularioCon(opciones, referencia),
            ),
    );
  }
}
