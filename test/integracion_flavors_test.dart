import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tarpon_mx/compartido/servicios/repositorio_cliente.dart';
import 'package:tarpon_mx/compartido/widgets/contenido_cliente.dart';
import 'package:tarpon_mx/modulos/admin/modulos_admin.dart';
import 'package:tarpon_mx/modulos/admin/repositorio_admin.dart';

void main() {
  test('Contrato simulado entre Admin y Cliente para catálogo, reportes, perfil y Storage', () async {
    final datos = <String, List<Map<String, dynamic>>>{
      for (final modulo in ModuloAdmin.values) modulo.tabla: [],
      'imagenes_productos': [],
      'puntos_especies': [],
    };
    final firmadas = <String, int>{};
    SupabaseClient conectar(String id) => SupabaseClient(
      'https://integracion.example.com',
      'publicable-de-prueba',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((peticion) async {
        final segmentos = peticion.url.pathSegments;
        http.Response json(Object contenido, [int estado = 200]) =>
            http.Response(
              jsonEncode(contenido),
              estado,
              request: peticion,
              headers: {'content-type': 'application/json'},
            );
        if (segmentos.first == 'auth') {
          String codificar(Object dato) => base64Url
              .encode(utf8.encode(jsonEncode(dato)))
              .replaceAll('=', '');
          final token =
              '${codificar({'alg': 'HS256'})}.${codificar({'sub': id, 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.firma-ficticia';
          return json({
            'access_token': token,
            'refresh_token': 'refresh-$id',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {'id': id, 'aud': 'authenticated', 'created_at': ''},
          });
        }
        if (segmentos.first == 'storage') {
          final ruta = segmentos.skip(5).join('/');
          final numero = (firmadas[ruta] ?? 0) + 1;
          firmadas[ruta] = numero;
          expect(segmentos[4], 'catalogo');
          if (numero == 1) return json({'message': 'Fallo temporal'}, 400);
          return json({
            'signedURL': '/object/sign/catalogo/$ruta?token=ficticio',
          });
        }
        final tabla = segmentos.last;
        final filas = datos[tabla]!;
        final query = peticion.url.queryParameters;
        if (peticion.method == 'POST') {
          final campos = jsonDecode(peticion.body) as Map<String, dynamic>;
          final nueva = {'id': '$tabla-${filas.length}', ...campos};
          filas.add(nueva);
          return json({'id': nueva['id']}, 201);
        }
        if (peticion.method == 'PATCH') {
          final fila = filas.singleWhere(
            (fila) => 'eq.${fila['id']}' == query['id'],
          );
          fila.addAll(jsonDecode(peticion.body) as Map<String, dynamic>);
          return json({'id': fila['id']});
        }
        if (tabla == 'perfiles') {
          expect(query['id'], 'eq.$id');
          return json(filas.singleWhere((fila) => fila['id'] == id));
        }
        if (tabla == 'reportes') {
          expect(query['usuario_id'], 'eq.$id');
          return json(filas.where((fila) => fila['usuario_id'] == id).toList());
        }
        expect(query['publicado'], 'eq.true');
        final visibles = filas.where((fila) => fila['publicado'] == true);
        switch (tabla) {
          case 'productos':
            expect(query['categorias_productos.publicado'], 'eq.true');
            expect(query['select'], contains('imagenes_productos(ruta,orden)'));
            return json([
              for (final fila in visibles)
                if (datos['categorias_productos']!.any(
                  (cat) =>
                      cat['id'] == fila['categoria_id'] &&
                      cat['publicado'] == true,
                ))
                  {...fila, 'imagenes_productos': datos['imagenes_productos']},
            ]);
          case 'promociones':
            expect(query['inicio'], startsWith('lte.'));
            expect(query['fin'], startsWith('gte.'));
            expect(query['productos.publicado'], 'eq.true');
            expect(
              query['productos.categorias_productos.publicado'],
              'eq.true',
            );
            final instante = DateTime.parse(query['fin']!.substring(4));
            return json([
              for (final fila in visibles)
                if (!instante.isBefore(
                      DateTime.parse(fila['inicio'] as String),
                    ) &&
                    !instante.isAfter(DateTime.parse(fila['fin'] as String)))
                  {...fila, 'productos': datos['productos']!.first},
            ]);
          case 'puntos_pesca':
            expect(query['puntos_especies.especies.publicado'], 'eq.true');
            expect(query['select'], contains('puntos_especies(especies!inner'));
            return json([
              for (final fila in visibles)
                {...fila, 'puntos_especies': datos['puntos_especies']},
            ]);
          case 'consejos':
            expect(query['categorias_consejos.publicado'], 'eq.true');
            return json(
              visibles
                  .where(
                    (fila) => datos['categorias_consejos']!.any(
                      (cat) =>
                          cat['id'] == fila['categoria_id'] &&
                          cat['publicado'] == true,
                    ),
                  )
                  .toList(),
            );
          default:
            return json(visibles.toList());
        }
      }),
    );

    final supabaseAdmin = conectar('admin-prueba');
    final supabaseCliente = conectar('cliente-prueba');
    addTearDown(supabaseAdmin.dispose);
    addTearDown(supabaseCliente.dispose);
    final admin = RepositorioAdmin(supabaseAdmin);
    await supabaseCliente.auth.signInWithPassword(
      email: 'cliente@example.com',
      password: 'ficticia',
    );
    final cliente = RepositorioCliente(supabaseCliente, 'cliente-prueba');

    await admin.guardar(ModuloAdmin.categorias, {
      'nombre': 'Categoría',
      'publicado': false,
    });
    await admin.guardar(ModuloAdmin.productos, {
      'categoria_id': 'categorias_productos-0',
      'nombre': 'Carrete',
      'publicado': true,
    });
    expect(await cliente.productos(), isEmpty);
    await admin.guardar(ModuloAdmin.categorias, {
      'publicado': true,
    }, id: 'categorias_productos-0');
    expect(
      (await cliente.categorias(equipo: true)).single['nombre'],
      'Categoría',
    );
    const ruta = 'admin/productos/foto.png';
    datos['imagenes_productos']!.add({'ruta': ruta, 'orden': 0});
    expect((await cliente.productos()).single['imagenes_productos'], [
      {'ruta': ruta, 'orden': 0},
    ]);
    await expectLater(
      cliente.firmar(ruta, personal: false),
      throwsA(isA<StorageException>()),
    );
    expect(
      await cliente.firmar(ruta, personal: false),
      contains('token=ficticio'),
    );
    await cliente.firmar(ruta, personal: false);
    expect(firmadas[ruta], 2);

    final ahora = DateTime.now().toUtc();
    for (final (titulo, fin) in [
      ('Vigente', ahora.add(const Duration(days: 1))),
      ('Vencida', ahora.subtract(const Duration(hours: 1))),
    ]) {
      await admin.guardar(ModuloAdmin.promociones, {
        'titulo': titulo,
        'producto_id': 'productos-0',
        'publicado': true,
        'inicio': ahora.subtract(const Duration(days: 1)).toIso8601String(),
        'fin': fin.toIso8601String(),
      });
    }
    final promocion = (await cliente.promociones()).single;
    expect(promocion['titulo'], 'Vigente');
    expect(
      promocionVigente(promocion, ahora.add(const Duration(days: 2))),
      isFalse,
    );

    await admin.guardar(ModuloAdmin.especies, {
      'nombre': 'Sábalo',
      'publicado': true,
    });
    await admin.guardar(ModuloAdmin.puntos, {
      'nombre': 'Punto',
      'publicado': true,
    });
    final especie = (await cliente.especies()).single;
    datos['puntos_especies']!.add({'especies': especie});
    expect((await cliente.puntosPesca()).single['puntos_especies'], [
      {'especies': especie},
    ]);

    await admin.guardar(ModuloAdmin.categoriasConsejos, {
      'nombre': 'Técnicas',
      'publicado': true,
    });
    await admin.guardar(ModuloAdmin.consejos, {
      'categoria_id': 'categorias_consejos-0',
      'titulo': 'Consejo',
      'publicado': false,
    });
    expect(await cliente.consejos(), isEmpty);
    await admin.guardar(ModuloAdmin.consejos, {
      'publicado': true,
    }, id: 'consejos-0');
    expect((await cliente.consejos()).single['titulo'], 'Consejo');

    datos['perfiles']!.add({
      'id': 'cliente-prueba',
      'nombre': 'Cliente',
      'rol': 'cliente',
    });
    expect((await cliente.perfil())['rol'], 'cliente');
    datos['reportes']!.addAll([
      {
        'id': 'reporte-propio',
        'usuario_id': 'cliente-prueba',
        'estado': 'pendiente',
      },
      {'id': 'reporte-ajeno', 'usuario_id': 'otro', 'estado': 'pendiente'},
    ]);
    await admin.guardar(ModuloAdmin.reportes, {
      'estado': 'resuelto',
      'respuesta': 'Atendido',
    }, id: 'reporte-propio');
    final reporte = (await cliente.archivos(ArchivoCliente.reportes)).single;
    expect(reporte['id'], 'reporte-propio');
    expect(reporte['respuesta'], 'Atendido');
  });

  testWidgets(
    'Reabrir y arrastrar para actualizar vuelven a consultar sin reinicio',
    (tester) async {
      var consultas = 0;
      Widget app(int revision) => MaterialApp(
        home: Scaffold(
          body: ConsultaCliente<int>(
            revision: revision,
            cargar: () async => ++consultas,
            builder: (_, cantidad, actualizar) => ListaCliente(
              actualizar: actualizar,
              children: [Text('Consulta $cantidad')],
            ),
          ),
        ),
      );
      await tester.pumpWidget(app(0));
      await tester.pumpAndSettle();
      expect(find.text('Consulta 1'), findsOneWidget);
      await tester.pumpWidget(app(1));
      await tester.pumpAndSettle();
      expect(find.text('Consulta 2'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.text('Consulta 3'), findsOneWidget);
    },
  );
}
