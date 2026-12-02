import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarpon_mx/compartido/widgets/contenido_cliente.dart';
import 'package:tarpon_mx/compartido/widgets/retroceso_app.dart';

void main() {
  testWidgets('Una consulta lenta permite reintentar y comparte la recarga', (
    tester,
  ) async {
    final primera = Completer<String>();
    final segunda = Completer<String>();
    var llamadas = 0;
    late Future<void> Function() recargar;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConsultaCliente<String>(
            cargar: () => ++llamadas == 1 ? primera.future : segunda.future,
            builder: (_, valor, actualizar) {
              recargar = actualizar;
              return Text(valor);
            },
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 20));
    await tester.pumpAndSettle();
    expect(
      find.text('La consulta tardó demasiado. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Reintentar'));
    segunda.complete('Contenido actualizado');
    await tester.pumpAndSettle();
    expect(find.text('Contenido actualizado'), findsOneWidget);
    final a = recargar();
    final b = recargar();
    expect(identical(a, b), isTrue);
    await tester.pumpAndSettle();
    expect(llamadas, 3);
  });
  testWidgets('El resumen y los apartados conservan el contenido completo', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TextoResumen('Uno dos tres cuatro cinco', palabras: 3),
              ApartadoCliente(
                titulo: 'Fuentes',
                children: [Text('Detalle documental')],
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Uno dos tres…'), findsOneWidget);
    await tester.tap(find.text('Ver más'));
    await tester.pumpAndSettle();
    expect(find.text('Uno dos tres cuatro cinco'), findsOneWidget);
    await tester.tap(find.text('Ver menos'));
    await tester.pumpAndSettle();
    expect(find.text('Uno dos tres…'), findsOneWidget);
    await tester.tap(find.text('Fuentes'));
    await tester.pumpAndSettle();
    expect(find.text('Detalle documental'), findsOneWidget);
    await tester.tap(find.text('Fuentes'));
    await tester.pumpAndSettle();
    expect(find.text('Detalle documental'), findsNothing);
  });

  testWidgets(
    'Atrás cierra el diálogo, protege la edición y reinicia los dos segundos',
    (tester) async {
      final nav = GlobalKey<NavigatorState>();
      var inicio = false;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          home: StatefulBuilder(
            builder: (context, cambiar) => RetrocesoInicio(
              enInicio: inicio,
              volver: () => cambiar(() => inicio = true),
              child: Scaffold(
                body: TextButton(
                  onPressed: () => abrirCliente<void>(
                    context,
                    const Scaffold(
                      body: ProtegerEdicion(
                        cambios: true,
                        ocupado: false,
                        child: Text('Detalle'),
                      ),
                    ),
                  ),
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await nav.currentState!.maybePop();
      await tester.pumpAndSettle();
      expect(find.text('¿Descartar cambios?'), findsOneWidget);
      await nav.currentState!.maybePop();
      await tester.pumpAndSettle();
      expect(find.text('Detalle'), findsOneWidget);
      await nav.currentState!.maybePop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Descartar'));
      await tester.pumpAndSettle();
      await nav.currentState!.maybePop();
      expect(inicio, isTrue);
      await tester.pump();
      expect(await nav.currentState!.maybePop(), isTrue);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Presiona nuevamente para salir.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(await nav.currentState!.maybePop(), isTrue);
      await tester.pump();
      expect(await nav.currentState!.maybePop(), isFalse);
    },
  );
}
