import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';

enum ConsultaComercial { general, producto, promocion }

class IconoWhatsApp extends StatelessWidget {
  const IconoWhatsApp({super.key});

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill="none" stroke="currentColor" stroke-width="1.8" d="M5 18l-1 3 4-1a8.5 8.5 0 1 0-3-2Z"/><path fill="currentColor" d="M8 7c-3 2 2 9 6 9 2 0 3-2 2-3l-2-1-1 1c-2-1-3-2-3-3l1-1-1-2Z"/></svg>',
    width: 24,
    height: 24,
    colorFilter: ColorFilter.mode(
      IconTheme.of(context).color ?? Colors.white,
      BlendMode.srcIn,
    ),
  );
}

String? numeroWhatsApp(String codigo, String nacional) {
  if (!RegExp(r'^[1-9][0-9]{0,2}$').hasMatch(codigo) ||
      !RegExp(r'^[0-9 ()-]+$').hasMatch(nacional.trim())) {
    return null;
  }
  final digitos = nacional.replaceAll(RegExp(r'[^0-9]'), '');
  if (codigo == '52' && !RegExp(r'^[1-9][0-9]{9}$').hasMatch(digitos)) {
    return null;
  }
  if (digitos.length < 6 ||
      codigo.length + digitos.length > 15 ||
      codigo.length + digitos.length < 10) {
    return null;
  }
  return '+$codigo$digitos';
}

String mensajeComercial(
  ConsultaComercial tipo, {
  String? nombre,
  String? modelo,
  String? precio,
  String? referencia,
  String comercio = 'Tharpon MX',
  String? predeterminado,
}) {
  final base = switch (tipo) {
    ConsultaComercial.general =>
      predeterminado?.trim().isNotEmpty == true
          ? predeterminado!.trim()
          : 'Hola, me gustaría recibir información sobre los artículos de pesca disponibles en $comercio.',
    ConsultaComercial.producto =>
      'Hola, me interesa el siguiente producto de $comercio: $nombre. ¿Podrían proporcionarme más información sobre su disponibilidad?',
    ConsultaComercial.promocion =>
      'Hola, me interesa la promoción $nombre de $comercio. ¿Continúa disponible?',
  };
  return [
    base,
    if (modelo != null && modelo.isNotEmpty) 'Modelo: $modelo.',
    if (referencia != null && referencia.isNotEmpty) 'Referencia: $referencia.',
    if (precio != null && precio.isNotEmpty) 'Precio: $precio.',
  ].join('\n');
}

Future<void> abrirWhatsApp(BuildContext context, Uri destino) async {
  for (final modo in [
    LaunchMode.externalNonBrowserApplication,
    LaunchMode.externalApplication,
  ]) {
    try {
      if (await launchUrl(destino, mode: modo)) return;
    } catch (_) {
      // El siguiente modo permite abrir el enlace en el navegador.
    }
  }
  if (context.mounted) {
    avisoCliente(context, 'No se pudo abrir el enlace de WhatsApp.');
  }
}

Uri? enlaceComercial(String? telefono, String mensaje) {
  if (telefono == null ||
      !RegExp(r'^\+?[0-9\s().-]+$').hasMatch(telefono.trim())) {
    return null;
  }
  var numero = telefono.replaceAll(RegExp(r'[^0-9]'), '');
  if (numero.length == 10 && !telefono.trim().startsWith('+')) {
    numero = '52$numero';
  }
  if (!RegExp(r'^[1-9][0-9]{9,14}$').hasMatch(numero)) return null;
  return Uri.https('wa.me', '/$numero', {'text': mensaje});
}

class ContactoComercial extends StatelessWidget {
  const ContactoComercial({
    super.key,
    required this.telefono,
    required this.mensaje,
  });
  final String? telefono;
  final String mensaje;

  @override
  Widget build(BuildContext context) {
    final destino = enlaceComercial(telefono, mensaje);
    return ListaCliente(
      children: [
        const EncabezadoApp(titulo: 'Mensaje precargado'),
        TarjetaApp(child: SelectableText(mensaje)),
        if (destino == null)
          const Text('La atención por WhatsApp no está disponible.'),
        FilledButton.icon(
          label: const Text('Abrir WhatsApp'),
          icon: const IconoWhatsApp(),
          onPressed: destino == null
              ? null
              : () => abrirWhatsApp(context, destino),
        ),
      ],
    );
  }
}
