import 'package:flutter/material.dart';

import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/cristal_app.dart';
import '../../nucleo/medidas_app.dart';
import '../../compartido/widgets/movimiento_cristal.dart';
import '../../compartido/widgets/estado_operacion.dart';

Future<T?> abrirDialogoAdmin<T>(
  BuildContext context, {
  required String titulo,
  required WidgetBuilder contenido,
}) => mostrarDialogoCristal<T>(
  context,
  builder: (context) => Dialog(
    backgroundColor: Colors.transparent,
    elevation: 0,
    insetPadding: const EdgeInsets.all(MedidasApp.normal),
    constraints: const BoxConstraints(maxWidth: 420),
    child: SuperficieCristal(
      flotante: true,
      difuminar: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(MedidasApp.interiorTarjeta),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: MedidasApp.normal,
          children: [
            EncabezadoApp(titulo: titulo),
            contenido(context),
          ],
        ),
      ),
    ),
  ),
);

Future<bool?> confirmarAdmin(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  required String accion,
  Widget? vistaPrevia,
}) => abrirDialogoAdmin<bool>(
  context,
  titulo: titulo,
  contenido: (context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: MedidasApp.medio,
    children: [
      Text(mensaje),
      if (vistaPrevia != null) AparicionApp(child: vistaPrevia),
      OverflowBar(
        alignment: MainAxisAlignment.end,
        spacing: MedidasApp.pequeno,
        overflowSpacing: MedidasApp.pequeno,
        children: [
          BotonSecundario(
            texto: 'Cancelar',
            alPulsar: () => Navigator.pop(context, false),
          ),
          BotonPrincipal(
            texto: accion,
            alPulsar: () => Navigator.pop(context, true),
          ),
        ],
      ),
    ],
  ),
);
