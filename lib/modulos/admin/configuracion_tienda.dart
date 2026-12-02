import 'package:flutter/material.dart';

import '../../compartido/servicios/limite_consulta.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/estado_operacion.dart';
import '../../compartido/widgets/retroceso_app.dart';
import '../equipamiento/contacto_comercial.dart';

class ConfiguracionTienda extends StatefulWidget {
  const ConfiguracionTienda({super.key, required this.cliente});
  final SupabaseClient cliente;

  @override
  State<ConfiguracionTienda> createState() => _ConfiguracionTiendaState();
}

class _ConfiguracionTiendaState extends State<ConfiguracionTienda> {
  static const _paises = {
    '52': 'México',
    '1': 'Estados Unidos y Canadá',
    '34': 'España',
    '54': 'Argentina',
    '56': 'Chile',
    '57': 'Colombia',
    '51': 'Perú',
    '502': 'Guatemala',
    '506': 'Costa Rica',
  };
  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _mensaje = TextEditingController();
  String _codigo = '52';
  bool _activo = false, _publicado = false, _guardando = false;
  (String, String, String, String, bool, bool) _original = (
    '',
    '',
    '',
    '52',
    false,
    false,
  );
  (String, String, String, String, bool, bool) get _actual => (
    _nombre.text,
    _telefono.text,
    _mensaje.text,
    _codigo,
    _activo,
    _publicado,
  );
  late Future<void> _carga = _cargar();

  Future<void> _cargar() async {
    final fila = await consultaAcotada(
      () async => widget.cliente
          .from('configuracion')
          .select(
            'nombre,whatsapp,whatsapp_pais,whatsapp_mensaje,whatsapp_activo,publicado',
          )
          .eq('id', 1)
          .maybeSingle(),
    );
    if (!mounted || fila == null) return;
    _nombre.text = fila['nombre'] as String;
    _codigo = fila['whatsapp_pais'] as String;
    final numero = fila['whatsapp'] as String? ?? '';
    _telefono.text = numero.startsWith('+$_codigo')
        ? numero.substring(_codigo.length + 1)
        : numero;
    _mensaje.text = fila['whatsapp_mensaje'] as String? ?? '';
    _activo = fila['whatsapp_activo'] == true;
    _publicado = fila['publicado'] == true;
    _original = _actual;
  }

  String? get _numero => numeroWhatsApp(_codigo, _telefono.text);

  Future<void> _guardar() async {
    if (_guardando || !_formulario.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      await widget.cliente
          .from('configuracion')
          .upsert({
            'id': 1,
            'nombre': _nombre.text.trim(),
            'whatsapp': _numero,
            'whatsapp_pais': _codigo,
            'whatsapp_mensaje': _mensaje.text.trim(),
            'whatsapp_activo': _activo,
            'publicado': _publicado,
          })
          .select('id')
          .single();
      if (mounted) {
        _original = _actual;
        avisoCliente(context, 'Configuración guardada.', exito: true);
      }
    } catch (_) {
      if (mounted) {
        avisoCliente(context, 'No se pudo guardar la configuración.');
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    _mensaje.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _carga,
    builder: (context, estado) {
      if (estado.connectionState != ConnectionState.done) {
        return const ListaCliente(children: [CargaPez()]);
      }
      if (estado.hasError) {
        return Center(
          child: TextButton(
            onPressed: () => setState(() => _carga = _cargar()),
            child: const Text('No se pudo cargar. Reintentar'),
          ),
        );
      }
      return ProtegerEdicion(
        cambios: _actual != _original,
        ocupado: _guardando,
        child: Form(
          key: _formulario,
          onChanged: () => setState(() {}),
          child: ListaCliente(
            children: [
              const EncabezadoApp(titulo: 'Configuración de tienda'),
              TarjetaApp(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    TextFormField(
                      controller: _nombre,
                      enabled: !_guardando,
                      maxLength: 120,
                      decoration: const InputDecoration(
                        labelText: 'Nombre comercial',
                      ),
                      validator: (valor) => valor!.trim().isEmpty
                          ? 'Escribe el nombre comercial.'
                          : null,
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: _codigo,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Código de país',
                      ),
                      items: [
                        for (final codigo in {..._paises.keys, _codigo})
                          DropdownMenuItem(
                            value: codigo,
                            child: Text(
                              '${_paises[codigo] ?? "Otro"} (+$codigo)',
                            ),
                          ),
                      ],
                      onChanged: _guardando
                          ? null
                          : (valor) => setState(() => _codigo = valor!),
                    ),
                    TextFormField(
                      controller: _telefono,
                      enabled: !_guardando,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Número nacional de WhatsApp',
                      ),
                      validator: (_) =>
                          (_activo || _telefono.text.trim().isNotEmpty) &&
                              _numero == null
                          ? 'Introduce un número válido para el país seleccionado.'
                          : null,
                    ),
                    TextFormField(
                      controller: _mensaje,
                      enabled: !_guardando,
                      maxLength: 500,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Mensaje predeterminado',
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Activar WhatsApp'),
                      value: _activo,
                      onChanged: _guardando
                          ? null
                          : (valor) => setState(() => _activo = valor),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Publicar configuración'),
                      value: _publicado,
                      onChanged: _guardando
                          ? null
                          : (valor) => setState(() => _publicado = valor),
                    ),
                    OutlinedButton.icon(
                      icon: const IconoWhatsApp(),
                      label: const Text('Probar enlace'),
                      onPressed: _guardando
                          ? null
                          : () {
                              final destino = enlaceComercial(
                                _numero,
                                mensajeComercial(
                                  ConsultaComercial.general,
                                  comercio: _nombre.text.trim(),
                                  predeterminado: _mensaje.text,
                                ),
                              );
                              if (destino == null) {
                                avisoCliente(
                                  context,
                                  'Introduce un número válido para probar el enlace.',
                                );
                              } else {
                                abrirWhatsApp(context, destino);
                              }
                            },
                    ),
                    if (_guardando)
                      const CargaPez(etiqueta: 'Guardando configuración…'),
                    BotonPrincipal(
                      texto: 'Guardar configuración',
                      alPulsar: _guardando ? null : _guardar,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
