import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tarpon_mx/compartido/servicios/servicio_autenticacion.dart';
import 'package:tarpon_mx/modulos/admin/modulos_admin.dart';
import 'package:tarpon_mx/modulos/admin/pantalla_admin.dart';
import 'package:tarpon_mx/modulos/admin/pantalla_gestion_admin.dart';
import 'package:tarpon_mx/modulos/admin/repositorio_admin.dart';

void main() {
  test(
    'Especies sube primero y limpia solo el archivo nuevo ante rechazo',
    () async {
      String? subida;
      var transferenciaConfirmada = false;
      final borradas = <String>[];
      final cliente = SupabaseClient(
        'https://admin.example.com',
        'clave-publicable-prueba',
        httpClient: MockClient((peticion) async {
          final ruta = peticion.url.path;
          if (ruta.startsWith('/storage/v1/object/catalogo/admin/especies/')) {
            subida = ruta.split('/catalogo/').last;
            return http.Response(jsonEncode({'Key': 'catalogo/$subida'}), 200);
          }
          if (ruta == '/rest/v1/especies') {
            expect(transferenciaConfirmada, isTrue);
            expect(peticion.method, 'PATCH');
            expect(
              peticion.url.queryParameters['imagen_path'],
              'eq.anterior.jpeg',
            );
            expect(jsonDecode(peticion.body)['imagen_path'], subida);
            return http.Response(
              '{"code":"42501","message":"rechazado"}',
              403,
              headers: {'content-type': 'application/json'},
              request: peticion,
            );
          }
          expect(ruta, '/storage/v1/object/catalogo');
          expect(peticion.method, 'DELETE');
          borradas.addAll(
            List<String>.from(jsonDecode(peticion.body)['prefixes']),
          );
          return http.Response('[]', 200);
        }),
      );
      addTearDown(cliente.dispose);
      final imagen = Uint8List(12)..setRange(0, 3, [255, 216, 255]);
      await expectLater(
        RepositorioAdmin(cliente).guardarConFoto(
          ModuloAdmin.especies,
          {'nombre': 'Ejemplo'},
          imagen,
          id: 'especie',
          fotoAnterior: 'anterior.jpeg',
          alTransferir: () {
            expect(subida, isNotNull);
            transferenciaConfirmada = true;
          },
        ),
        throwsA(isA<PostgrestException>()),
      );
      expect(borradas, [subida]);
    },
  );

  testWidgets('El menú flotante abre un módulo y vuelve al resumen', (
    tester,
  ) async {
    final repo = _CatalogoPrueba();
    await tester.pumpWidget(
      MaterialApp(
        home: PantallaAdmin(
          perfil: const PerfilAutenticado(
            id: 'admin-1',
            nombre: 'Admin',
            rol: RolPerfil.admin,
          ),
          cerrarSesion: () async {},
          repositorio: repo,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final menu = find.byTooltip('Menú administrativo');
    expect(find.byTooltip('Perfil administrativo'), findsOneWidget);
    expect(find.text('Panel administrativo'), findsOneWidget);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Productos'));
    await tester.pumpAndSettle();
    expect(find.text('Productos'), findsOneWidget);
    expect(find.text('Nuevo registro'), findsOneWidget);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    expect(find.text('Panel administrativo'), findsOneWidget);
  });

  test(
    'El dashboard solicita conteos exactos y promociones vigentes',
    () async {
      final cliente = SupabaseClient(
        'https://admin.example.com',
        'clave-publicable-prueba',
        httpClient: MockClient((peticion) async {
          final query = peticion.url.queryParameters;
          final cantidad = switch (peticion.url.pathSegments.last) {
            'perfiles' => 12,
            'productos' => 8,
            'promociones' => 2,
            'reportes' when query.containsKey('estado') => 3,
            'reportes' => 0,
            _ => throw StateError('Consulta inesperada'),
          };
          final esPromocion = peticion.url.path.endsWith('/promociones');
          expect(peticion.method, esPromocion ? 'GET' : 'HEAD');
          expect(
            peticion.headers.entries
                .firstWhere((h) => h.key.toLowerCase() == 'prefer')
                .value,
            contains('count=exact'),
          );
          if (esPromocion) {
            expect(query['publicado'], 'eq.true');
            expect(query['productos.publicado'], 'eq.true');
            expect(
              query['productos.categorias_productos.publicado'],
              'eq.true',
            );
            expect(query['inicio'], startsWith('lte.'));
            expect(query['fin'], startsWith('gte.'));
          }
          return http.Response(
            esPromocion ? '[{"id":"oferta"}]' : '',
            200,
            headers: {
              'content-range': esPromocion ? '0-0/$cantidad' : '*/$cantidad',
              if (esPromocion) 'content-type': 'application/json',
            },
            request: peticion,
          );
        }),
      );
      addTearDown(cliente.dispose);
      final resumen = await RepositorioAdmin(cliente).resumen();
      expect(resumen.usuarios, 12);
      expect(resumen.productos, 8);
      expect(resumen.promociones, 2);
      expect(resumen.reportes, 3);
      expect(resumen.actividad.map((dia) => dia.reportes), List.filled(7, 0));
    },
  );

  test('Productos actualiza únicamente el ID seleccionado', () async {
    final cliente = SupabaseClient(
      'https://admin.example.com',
      'clave-publicable-prueba',
      httpClient: MockClient((peticion) async {
        expect(peticion.method, 'PATCH');
        expect(peticion.url.path, '/rest/v1/productos');
        expect(peticion.url.queryParameters['id'], 'eq.producto-1');
        expect(peticion.url.queryParameters['select'], 'id');
        expect(jsonDecode(peticion.body), {'publicado': true});
        return http.Response(
          '{"id":"producto-1"}',
          200,
          headers: {'content-type': 'application/json'},
          request: peticion,
        );
      }),
    );
    addTearDown(cliente.dispose);
    await RepositorioAdmin(cliente)
        .guardar(ModuloAdmin.productos, {'publicado': true}, id: 'producto-1');
  });

  testWidgets('Categorías crea un borrador y actualiza el listado', (
    tester,
  ) async {
    final repo = _CatalogoPrueba();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PantallaGestionAdmin(
            repo: repo,
            modulo: ModuloAdmin.categorias,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No se encontraron registros.'), findsOneWidget);
    await tester.tap(find.text('Nuevo registro'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre de categoría'),
      'Anzuelos',
    );
    await tester.tap(find.text('Guardar borrador'));
    await tester.pumpAndSettle();
    expect(repo.filas.single, containsPair('orden', 0));
    expect(repo.filas.single, containsPair('publicado', false));
    expect(find.text('Anzuelos'), findsOneWidget);
    expect(find.text('Borrador'), findsOneWidget);
  });

  test('Reportes permite responder y Usuarios no intenta escribir', () async {
    var llamadas = 0;
    final cliente = SupabaseClient(
      'https://admin.example.com',
      'clave-publicable-prueba',
      httpClient: MockClient((peticion) async {
        llamadas++;
        expect(peticion.method, 'PATCH');
        expect(peticion.url.path, '/rest/v1/reportes');
        expect(peticion.url.queryParameters['id'], 'eq.reporte-1');
        expect(jsonDecode(peticion.body), {
          'estado': 'en_revision',
          'respuesta': 'Recibido.',
        });
        return http.Response(
          '{"id":"reporte-1"}',
          200,
          headers: {'content-type': 'application/json'},
          request: peticion,
        );
      }),
    );
    addTearDown(cliente.dispose);
    final repo = RepositorioAdmin(cliente);
    await repo.guardar(ModuloAdmin.reportes, {
      'estado': EstadoReporte.enRevision.valor,
      'respuesta': 'Recibido.',
    }, id: 'reporte-1');
    await expectLater(
      repo.eliminar(ModuloAdmin.reportes, 'reporte-1'),
      throwsStateError,
    );
    await expectLater(
      repo.guardar(ModuloAdmin.usuarios, {'rol': 'admin'}, id: 'usuario-1'),
      throwsStateError,
    );
    expect(llamadas, 1);
  });

  test(
    'Desvincular especies filtra por ambos IDs y rechaza una foto inválida',
    () async {
      var llamadas = 0;
      final cliente = SupabaseClient(
        'https://admin.example.com',
        'clave-publicable-prueba',
        httpClient: MockClient((peticion) async {
          llamadas++;
          expect(peticion.method, 'DELETE');
          expect(peticion.url.path, '/rest/v1/puntos_especies');
          expect(peticion.url.queryParameters['punto_id'], 'eq.punto-1');
          expect(peticion.url.queryParameters['especie_id'], 'eq.especie-1');
          return http.Response(
            '{"especie_id":"especie-1"}',
            200,
            request: peticion,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(cliente.dispose);
      final repo = RepositorioAdmin(cliente);
      await repo.desvincularEspecie('punto-1', 'especie-1');
      await expectLater(
        repo.adjuntarFoto(ModuloAdmin.productos, 'producto-1', Uint8List(1)),
        throwsFormatException,
      );
      expect(llamadas, 1);
    },
  );
}

class _CatalogoPrueba implements RepositorioAdmin {
  final filas = <FilaAdmin>[];

  @override
  Future<ResumenAdmin> resumen() async => (
    usuarios: 1,
    productos: 0,
    promociones: 0,
    reportes: 0,
    actividad: const <ActividadAdmin>[],
  );

  @override
  Future<List<FilaAdmin>> listar(
    ModuloAdmin modulo, {
    required int pagina,
    String busqueda = '',
    bool? publicado,
    EstadoReporte? estado,
  }) async => List.of(filas);

  @override
  Future<void> guardar(
    ModuloAdmin modulo,
    FilaAdmin datos, {
    String? id,
  }) async {
    filas.add({'id': 'categoria-nueva', ...datos});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
