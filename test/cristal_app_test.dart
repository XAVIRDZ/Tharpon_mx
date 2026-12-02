import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarpon_mx/compartido/widgets/encabezado_navegacion.dart';
import 'package:tarpon_mx/compartido/widgets/contenido_cliente.dart';
import 'package:tarpon_mx/compartido/servicios/repositorio_cliente.dart';
import 'package:tarpon_mx/compartido/widgets/logo_tarpon.dart';
import 'package:tarpon_mx/compartido/servicios/servicio_autenticacion.dart';
import 'package:tarpon_mx/compartido/widgets/cristal_app.dart';
import 'package:tarpon_mx/compartido/widgets/estado_operacion.dart';
import 'package:tarpon_mx/main.dart';
import 'package:tarpon_mx/nucleo/tema_app.dart';

void main() {
  testWidgets('El avatar cambia con la sesión y descarta rutas ajenas', (
    tester,
  ) async {
    final repo = _RepoAvatar();
    addTearDown(repo.avatar.dispose);
    await tester.pumpWidget(MaterialApp(home: AvatarEncabezado(repo: repo)));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FotoCliente>(find.byType(FotoCliente)).ruta,
      'propia/inicial.jpeg',
    );
    repo.avatar.value = 'propia/nueva.jpeg';
    await tester.pumpAndSettle();
    expect(
      tester.widget<FotoCliente>(find.byType(FotoCliente)).ruta,
      'propia/nueva.jpeg',
    );
    repo.avatar.value = 'ajena/no.jpeg';
    await tester.pumpAndSettle();
    expect(find.byType(FotoCliente), findsNothing);
    expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
  });
  testWidgets('Cliente y Admin heredan el fondo y tema de cristal', (
    tester,
  ) async {
    for (final variante in [RolPerfil.cliente, RolPerfil.admin]) {
      await tester.pumpWidget(TarponMX(variante: variante));
      await tester.pumpAndSettle();
      expect(find.byType(FondoCristal), findsOneWidget);
      final pantalla = tester.element(find.byType(Scaffold).first);
      final tema = Theme.of(pantalla);
      expect(tema.scaffoldBackgroundColor, Colors.transparent);
      expect(tema.appBarTheme.backgroundColor, Colors.transparent);
      expect(tema.cardTheme.color, TemaApp.superficieCristal);
      expect(tema.bottomSheetTheme.modalBackgroundColor, TemaApp.panelCristal);
    }
  });

  testWidgets(
    'El fondo se desplaza despacio y se fija con movimiento reducido',
    (tester) async {
      Future<void> mostrar({required bool reducido}) => tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reducido),
            child: FondoCristal(animar: true, child: const SizedBox.expand()),
          ),
        ),
      );
      double x() => tester
          .widget<Transform>(
            find.descendant(
              of: find.byType(FondoCristal),
              matching: find.byType(Transform),
            ),
          )
          .transform
          .storage[12];
      await mostrar(reducido: false);
      expect(x(), 0);
      await tester.pump(const Duration(seconds: 3));
      expect(x(), inExclusiveRange(0, 8));
      await mostrar(reducido: true);
      expect(x(), 0);
      await tester.pump(const Duration(seconds: 3));
      expect(x(), 0);
    },
  );

  testWidgets('Encabezado mantiene el logo claro y las acciones de cristal', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.oscuro,
        home: Scaffold(
          appBar: EncabezadoNavegacion(abrirMenu: () {}, abrirPerfil: () {}),
        ),
      ),
    );
    final logo = tester.widget<LogoTharpon>(find.byType(LogoTharpon));
    expect(logo.variante, VarianteLogo.fondoOscuro);
    expect(find.byType(CristalAccion), findsNWidgets(2));
  });

  testWidgets(
    'Alto contraste evita el filtro y movimiento reducido detiene la carga',
    (tester) async {
      Future<void> mostrar({required bool accesible}) => tester.pumpWidget(
        MaterialApp(
          theme: TemaApp.oscuro,
          home: MediaQuery(
            data: MediaQueryData(
              highContrast: accesible,
              disableAnimations: accesible,
            ),
            child: const Scaffold(
              body: SuperficieCristal(
                flotante: true,
                difuminar: true,
                child: CargaPez(),
              ),
            ),
          ),
        ),
      );
      await mostrar(accesible: false);
      expect(find.byType(BackdropFilter), findsOneWidget);
      final pintura = find.descendant(
        of: find.byType(CargaPez),
        matching: find.byType(CustomPaint),
      );
      expect(pintura, findsOneWidget);
      final pintor = tester.widget<CustomPaint>(pintura).painter!;
      var cambios = 0;
      void registrar() => cambios++;
      pintor.addListener(registrar);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(cambios, greaterThan(0));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      final antesDePausa = cambios;
      await tester.pump(const Duration(milliseconds: 60));
      expect(cambios, antesDePausa);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await mostrar(accesible: true);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(pintura, findsOneWidget);
      final antesDeReducir = cambios;
      await tester.pump(const Duration(milliseconds: 60));
      expect(cambios, antesDeReducir);
      pintor.removeListener(registrar);
      expect(find.bySemanticsLabel('Cargando…'), findsOneWidget);
      expect(find.text('Cargando…'), findsNothing);
      expect(find.text('Cargando información'), findsNothing);
    },
  );
}

class _RepoAvatar implements RepositorioCliente {
  @override
  final avatar = ValueNotifier<String?>(null);
  @override
  String get usuarioId => 'propia';
  @override
  Future<FilaCliente> perfil() async {
    avatar.value = 'propia/inicial.jpeg';
    return {'avatar_path': avatar.value};
  }

  @override
  Future<String> firmar(
    String ruta, {
    required bool personal,
    bool renovar = false,
  }) async => throw StateError('Firma de prueba no disponible.');
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
