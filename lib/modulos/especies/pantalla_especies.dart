import 'package:flutter/material.dart';

import '../../compartido/servicios/repositorio_cliente.dart';
import '../../compartido/widgets/catalogo_cliente.dart';
import '../../nucleo/modulo_app.dart';

class PantallaEspecies extends StatelessWidget {
  const PantallaEspecies({
    super.key,
    this.repo,
    this.revision = 0,
    this.abrirRelacionado,
    this.especieId,
  });
  final int revision;
  final RepositorioCliente? repo;
  final String? especieId;
  final void Function(ModuloApp, FilaCliente)? abrirRelacionado;
  @override
  Widget build(BuildContext context) => repo == null
      ? const Center(child: Text('Especies de peces'))
      : CatalogoCliente(
          repo: repo!,
          tipo: TipoCatalogo.especies,
          revision: revision,
          abrirRelacionado: abrirRelacionado,
          especieId: especieId,
        );
}
