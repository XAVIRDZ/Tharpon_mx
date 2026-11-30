import 'package:flutter/material.dart';

import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/estado_operacion.dart';
import '../../nucleo/colores_app.dart';
import 'modulos_admin.dart';
import 'repositorio_admin.dart';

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
  bool _ocupado = false;
  String? _error;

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
    if (_ocupado || !formulario.validate()) return;
    formulario.save();
    if (widget.modulo == ModuloAdmin.promociones &&
        !DateTime.parse(_valores['fin'] as String)
            .isAfter(DateTime.parse(_valores['inicio'] as String))) {
      setState(() => _error = 'El fin debe ser posterior al inicio.');
      return;
    }
    setState(() {
      _error = null;
      _ocupado = true;
    });
    try {
      await widget.repo.guardar(widget.modulo, {
        ..._valores,
        'publicado': ?publicar,
      }, id: widget.fila?['id'] as String?);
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
        onChanged: _ocupado || elementos.isEmpty ? null : (_) {},
        validator: (valor) => _validar(campo, valor),
        onSaved: (valor) => _valores[campo.clave] = valor,
      );
    }
    return TextFormField(
      initialValue: inicial,
      enabled: !_ocupado,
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
        fillColor: ColoresApp.tarjeta,
      ),
      validator: (valor) => _validar(campo, valor),
      onSaved: (valor) => _valores[campo.clave] = _convertir(campo, valor),
    );
  }

  Widget _formularioCon(List<FilaAdmin> opciones, ReferenciaAdmin? referencia) {
    final fila = widget.fila;
    final disponible = referencia == null || opciones.isNotEmpty;
    final modulo = widget.modulo;
    return PopScope(
      canPop: !_ocupado,
      child: Form(
        key: _formulario,
        child: ListaCliente(
          children: [
            if (modulo == ModuloAdmin.reportes && fila != null) ...[
              EncabezadoApp(
                titulo: textoRegistro(modulo, fila),
                descripcion: fechaLocal(dato(fila, 'creado_en')),
              ),
              Text(dato(fila, 'descripcion')),
            ],
            for (final campo in modulo.campos) _campo(campo, opciones),
            if (!disponible)
              const EstadoOperacion(
                tipo: TipoEstadoOperacion.vacio,
                mensaje: 'Crea primero el registro que necesitas asociar.',
              ),
            if (_error case final error?)
              EstadoOperacion(tipo: TipoEstadoOperacion.error, mensaje: error),
            if (_ocupado)
              const LinearProgressIndicator()
            else if (modulo.publicable)
              OverflowBar(
                spacing: 8,
                children: [
                  BotonPrincipal(
                    texto: 'Publicar',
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
