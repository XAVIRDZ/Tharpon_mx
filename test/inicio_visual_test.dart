import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tarpon_mx/compartido/servicios/repositorio_cliente.dart';
import 'package:tarpon_mx/compartido/servicios/servicio_geografico.dart';
import 'package:tarpon_mx/compartido/widgets/panel_geografico.dart';
import 'package:tarpon_mx/modulos/inicio/pantalla_inicio.dart';
import 'package:tarpon_mx/modulos/inicio/promociones_inicio.dart';
import 'package:tarpon_mx/nucleo/tema_app.dart';

void main() {
  testWidgets('Inicio distingue el oleaje de la serie real de nivel del mar', (
    tester,
  ) async {
    final entorno = EntornoGeo(
      repositorio: RepositorioGeo(
        ClienteGeo(
          MockClient(
            (_) async => http.Response(
              '{"current":{"time":"2026-11-30T09:00","wave_height":1.2,'
              '"weather_code":95,"temperature_2m":28},'
              '"hourly":{"time":["2026-11-30T09:00","2026-11-30T10:00"],'
              '"sea_level_height_msl":[0.1,0.4]}}',
              200,
            ),
          ),
        ),
      ),
    );
    final puntos = ValueNotifier(Future.value(<FilaCliente>[]));
    addTearDown(entorno.dispose);
    addTearDown(puntos.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: TemaApp.oscuro,
        home: Scaffold(
          body: PantallaInicio(
            onAbrirModulo: (_) {},
            onAbrirPromociones: () {},
            entorno: entorno,
            puntos: puntos,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Oleaje'), findsOneWidget);
    expect(find.text('Nivel medio del mar'), findsOneWidget);
    expect(find.byIcon(Icons.thunderstorm_outlined), findsOneWidget);
    final grafica = tester.widget<GraficaGeo>(find.byType(GraficaGeo));
    expect(grafica.compacta, isTrue);
    expect(grafica.pasos.map((paso) => paso.numero(grafica.campo)), [.1, .4]);

    entorno.mar.value = Future.value(
      RespuestaGeo(
        PronosticoGeo.desde({
          'current': {'time': '2026-11-30T09:00', 'wave_height': 1.2},
        }),
        DateTime.now(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Oleaje'), findsOneWidget);
    expect(find.text('Sin serie de nivel del mar'), findsOneWidget);
    expect(find.byType(GraficaGeo), findsNothing);
  });

  testWidgets('Carrusel muestra ofertas vigentes y contempla lista vacia', (
    tester,
  ) async {
    final ahora = DateTime.now();
    FilaCliente oferta(String titulo, DateTime fin) => {
      'titulo': titulo,
      'inicio': ahora.subtract(const Duration(days: 2)).toIso8601String(),
      'fin': fin.toIso8601String(),
      'precio_oferta': 349,
      'productos': {'nombre': 'Equipo'},
    };
    final vigente = oferta(
      'Oferta vigente',
      ahora.add(const Duration(days: 1)),
    );
    final vencida = oferta(
      'Oferta vencida',
      ahora.subtract(const Duration(days: 1)),
    );
    var aperturas = 0;
    Future<void> mostrar(List<FilaCliente> ofertas) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TemaApp.oscuro,
          home: Scaffold(
            body: PromocionesInicio(
              consulta: Future.value(ofertas),
              repo: null,
              alAbrir: () => aperturas++,
              reintentar: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await mostrar([vigente, vencida]);
    expect(find.text('Oferta vigente'), findsOneWidget);
    expect(find.text('Oferta vencida'), findsNothing);
    await tester.tap(find.text('Oferta vigente'));
    expect(aperturas, 1);
    await mostrar([vencida]);
    expect(find.text('No hay promociones vigentes.'), findsOneWidget);
    expect(find.text('Ver promociones'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
