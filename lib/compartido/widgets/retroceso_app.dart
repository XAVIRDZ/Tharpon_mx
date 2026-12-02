import 'dart:async';

import 'package:flutter/material.dart';


class RetrocesoInicio extends StatefulWidget {
  const RetrocesoInicio({
    super.key,
    required this.enInicio,
    required this.volver,
    required this.child,
  });
  final bool enInicio;
  final VoidCallback volver;
  final Widget child;

  @override
  State<RetrocesoInicio> createState() => _RetrocesoInicioState();
}

class _RetrocesoInicioState extends State<RetrocesoInicio> {
  static const _intervalo = Duration(seconds: 2);
  Timer? _confirmacion;

  @override
  void didUpdateWidget(covariant RetrocesoInicio anterior) {
    super.didUpdateWidget(anterior);
    if (!widget.enInicio) {
      _confirmacion?.cancel();
      _confirmacion = null;
    }
  }

  @override
  void dispose() {
    _confirmacion?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: widget.enInicio && _confirmacion != null,
    onPopInvokedWithResult: (salio, _) {
      if (salio) return;
      if (!widget.enInicio) {
        widget.volver();
        return;
      }
      if (_confirmacion != null) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Presiona nuevamente para salir.'),
            duration: _intervalo,
            behavior: SnackBarBehavior.floating,
          ),
        );
      setState(
        () => _confirmacion = Timer(_intervalo, () {
          if (mounted) setState(() => _confirmacion = null);
        }),
      );
    },
    child: widget.child,
  );
}

class ProtegerEdicion extends StatefulWidget {
  const ProtegerEdicion({
    super.key,
    required this.cambios,
    required this.ocupado,
    required this.child,
  });
  final bool cambios, ocupado;
  final Widget child;

  @override
  State<ProtegerEdicion> createState() => _ProtegerEdicionState();
}

class _ProtegerEdicionState extends State<ProtegerEdicion> {
  bool _confirmando = false;

  Future<void> _salir(bool salio, Object? _) async {
    if (salio || widget.ocupado || !widget.cambios || _confirmando) return;
    _confirmando = true;
    final descartar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Descartar cambios?'),
        content: const Text(
          'Los cambios de este formulario aún no se han guardado.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Seguir editando'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    _confirmando = false;
    if (mounted && descartar == true) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !widget.cambios && !widget.ocupado,
    onPopInvokedWithResult: _salir,
    child: widget.child,
  );
}
