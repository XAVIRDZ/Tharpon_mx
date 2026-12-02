import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../compartido/modelos/relacion_guia.dart';
import '../../compartido/servicios/repositorio_cliente.dart';

import 'modulos_admin.dart';

typedef FotoAdmin = ({String id, String ruta});
typedef FilaAdmin = Map<String, dynamic>;
typedef ActividadAdmin = ({DateTime dia, int reportes});
typedef ResumenAdmin = ({
  int usuarios,
  int productos,
  int promociones,
  int reportes,
  List<ActividadAdmin> actividad,
});

class RepositorioAdmin {
  const RepositorioAdmin(this._cliente);

  final SupabaseClient _cliente;

  Future<ResumenAdmin> resumen() async {
    final ahora = DateTime.now();
    final instante = ahora.toUtc().toIso8601String();
    final (usuarios, productos, promociones, reportes, actividad) = await (
      _cliente.from('perfiles').count(CountOption.exact),
      _cliente.from('productos').count(CountOption.exact),
      _contarPromocionesVisibles(instante),
      _cliente
          .from('reportes')
          .count(CountOption.exact)
          .eq('estado', 'pendiente'),
      Future.wait(
        List.generate(7, (indice) async {
          final dia = DateTime(ahora.year, ahora.month, ahora.day - 6 + indice);
          final siguiente = DateTime(dia.year, dia.month, dia.day + 1);
          final cantidad = await _cliente
              .from('reportes')
              .count(CountOption.exact)
              .gte('creado_en', dia.toUtc().toIso8601String())
              .lt('creado_en', siguiente.toUtc().toIso8601String());
          return (dia: dia, reportes: cantidad);
        }),
      ),
    ).wait;
    return (
      usuarios: usuarios,
      productos: productos,
      promociones: promociones,
      reportes: reportes,
      actividad: actividad,
    );
  }

  Future<int> _contarPromocionesVisibles(String instante) async {
    final resultado = await _cliente
        .from('promociones')
        .select('id,productos!inner(id,categorias_productos!inner(id))')
        .eq('publicado', true)
        .eq('productos.publicado', true)
        .eq('productos.categorias_productos.publicado', true)
        .lte('inicio', instante)
        .gte('fin', instante)
        .range(0, 0)
        .count(CountOption.exact);
    return resultado.count;
  }

  static const tamanoPagina = 24;

  Future<List<FilaAdmin>> listar(
    ModuloAdmin modulo, {
    required int pagina,
    String busqueda = '',
    bool? publicado,
    EstadoReporte? estado,
  }) async {
    var consulta = _cliente.from(modulo.tabla).select(modulo.seleccion);
    if (busqueda.isNotEmpty) {
      final literal = busqueda.replaceAllMapped(
        RegExp(r'[\\%_*]'),
        (m) => '\\${m[0]}',
      );
      consulta = consulta.ilike(modulo.nombre, '%$literal%');
    }
    if (publicado != null) consulta = consulta.eq('publicado', publicado);
    if (estado != null) consulta = consulta.eq('estado', estado.valor);
    final inicio = pagina * tamanoPagina;
    return consulta
        .order(modulo.orden, ascending: modulo != ModuloAdmin.reportes)
        .order('id', ascending: true)
        .range(inicio, inicio + tamanoPagina);
  }

  Future<List<FilaAdmin>> opciones(ReferenciaAdmin referencia) async {
    return _opciones(referencia.tabla, 'nombre');
  }

  Future<List<FilaAdmin>> opcionesGuia(RelacionGuia tipo) => switch (tipo) {
    RelacionGuia.consejos => _opciones('consejos', 'titulo'),
    RelacionGuia.equipo => opciones(ReferenciaAdmin.categoriasProducto),
  };

  Future<List<FilaAdmin>> _opciones(String tabla, String nombre) async {
    final opciones = <FilaAdmin>[];
    const bloque = 100;
    while (true) {
      final filas = await _cliente
          .from(tabla)
          .select(nombre == 'nombre' ? 'id,nombre' : 'id,nombre:$nombre')
          .order(nombre, ascending: true)
          .order('id', ascending: true)
          .range(opciones.length, opciones.length + bloque - 1);
      opciones.addAll(filas);
      if (filas.length < bloque) return opciones;
    }
  }

  Future<Set<String>?> relacionesGuia(String especieId, RelacionGuia tipo) =>
      catalogoVisual().idsRelacionGuia(especieId, tipo);

  Future<void> guardarRelacionGuia(
    String especieId,
    RelacionGuia tipo,
    String destino,
    bool asociar,
  ) async {
    final tabla = _cliente.from(tipo.tabla);
    if (asociar) {
      await tabla.upsert(
        {'especie_id': especieId, tipo.columna: destino},
        onConflict: 'especie_id,${tipo.columna}',
        ignoreDuplicates: true,
      );
    } else {
      await tabla
          .delete()
          .eq('especie_id', especieId)
          .eq(tipo.columna, destino);
    }
  }

  Future<void> guardar(
    ModuloAdmin modulo,
    FilaAdmin datos, {
    String? id,
  }) async {
    if (modulo.modo == ModoGestion.consulta ||
        (modulo.modo == ModoGestion.reportes && id == null)) {
      throw StateError('Operación no disponible para este módulo.');
    }
    final tabla = _cliente.from(modulo.tabla);
    if (id == null) {
      await tabla.insert(datos).select('id').single();
    } else {
      await tabla.update(datos).eq('id', id).select('id').single();
    }
  }

  Future<void> eliminar(ModuloAdmin modulo, String id) async {
    if (!modulo.publicable) {
      throw StateError('Operación no disponible para este módulo.');
    }
    await _cliente
        .from(modulo.tabla)
        .delete()
        .eq('id', id)
        .select('id')
        .single();
  }

  RepositorioCliente catalogoVisual() {
    final usuario = _cliente.auth.currentUser;
    if (usuario == null) {
      throw StateError('Sesión administrativa no disponible.');
    }
    return RepositorioCliente(_cliente, usuario.id);
  }

  Future<List<FotoAdmin>> fotos(ModuloAdmin modulo, String id) async {
    if (modulo == ModuloAdmin.productos) {
      final filas = await _cliente
          .from('imagenes_productos')
          .select('id,ruta')
          .eq('producto_id', id)
          .order('orden')
          .order('id');
      return [
        for (final fila in filas)
          (id: fila['id'] as String, ruta: fila['ruta'] as String),
      ];
    }
    final columna = modulo.columnaFoto!;
    final fila = await _cliente
        .from(modulo.tabla)
        .select(columna)
        .eq('id', id)
        .single();
    final ruta = fila[columna] as String?;
    return ruta == null || ruta.isEmpty ? [] : [(id: id, ruta: ruta)];
  }

  Future<void> adjuntarFoto(
    ModuloAdmin modulo,
    String id,
    Uint8List imagen, {
    void Function()? alTransferir,
  }) async {
    final columna = modulo.columnaFoto;
    if (modulo != ModuloAdmin.productos && columna == null) {
      throw StateError('Este módulo no admite fotografías.');
    }
    await _conFotoCatalogo(modulo, id, imagen, (ruta) async {
      if (columna == null) {
        await _cliente
            .from('imagenes_productos')
            .insert({'producto_id': id, 'ruta': ruta})
            .select('id')
            .single();
      } else {
        await guardar(modulo, {columna: ruta}, id: id);
      }
    }, alTransferir: alTransferir);
  }

  Future<void> guardarConFoto(
    ModuloAdmin modulo,
    FilaAdmin datos,
    Uint8List imagen, {
    String? id,
    String? fotoAnterior,
    void Function()? alTransferir,
  }) async {
    final columna = modulo.columnaFoto;
    if (columna == null) {
      throw StateError('Este módulo no admite fotografía principal.');
    }
    final azar = _hexFoto();
    final identificador =
        id ??
        '${azar.substring(0, 8)}-${azar.substring(8, 12)}-4${azar.substring(13, 16)}-8${azar.substring(17, 20)}-${azar.substring(20)}';
    await _conFotoCatalogo(modulo, identificador, imagen, (ruta) async {
      final campos = {...datos, columna: ruta};
      if (id == null) {
        await guardar(modulo, {...campos, 'id': identificador});
      } else {
        final consulta = _cliente
            .from(modulo.tabla)
            .update(campos)
            .eq('id', id);
        await (fotoAnterior == null
                ? consulta.isFilter(columna, null)
                : consulta.eq(columna, fotoAnterior))
            .select('id')
            .single();
      }
    }, alTransferir: alTransferir);
  }

  String _hexFoto() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<void> _conFotoCatalogo(
    ModuloAdmin modulo,
    String id,
    Uint8List imagen,
    Future<void> Function(String ruta) guardarRuta, {
    void Function()? alTransferir,
  }) async {
    final formato = formatoFoto(imagen);
    if (formato == null) {
      throw const FormatException('Selecciona JPG, PNG o WebP de hasta 5 MB.');
    }
    final nombre = _hexFoto();
    final ruta = 'admin/${modulo.tabla}/$id/$nombre.$formato';
    final bucket = _cliente.storage.from('catalogo');
    Future<void> limpiarNueva() async {
      try {
        await bucket.remove([ruta]);
      } catch (_) {
        // La limpieza no sustituye el fallo original.
      }
    }

    try {
      await bucket.uploadBinary(
        ruta,
        imagen,
        fileOptions: FileOptions(contentType: 'image/$formato'),
      );
    } on Exception {
      await limpiarNueva();
      rethrow;
    }
    alTransferir?.call();
    try {
      await guardarRuta(ruta);
    } on PostgrestException catch (error) {
      // Se limpia solo si el servidor confirmó el rechazo de la escritura.
      final codigo = error.code ?? '';
      if (codigo == 'PGRST116' ||
          RegExp(r'^(22|23|42)[A-Z0-9]{3}$').hasMatch(codigo)) {
        await limpiarNueva();
      }
      rethrow;
    }
  }

  Future<void> desvincularFoto(
    ModuloAdmin modulo,
    String id,
    FotoAdmin foto,
  ) async {
    if (modulo == ModuloAdmin.productos) {
      await _cliente
          .from('imagenes_productos')
          .delete()
          .eq('producto_id', id)
          .eq('id', foto.id)
          .select('id')
          .single();
    } else {
      final columna = modulo.columnaFoto!;
      await _cliente
          .from(modulo.tabla)
          .update({columna: null})
          .eq('id', id)
          .eq(columna, foto.ruta)
          .select('id')
          .single();
    }
  }

  Future<List<FilaAdmin>> especiesDePunto(String punto) async {
    final filas = await _cliente
        .from('puntos_especies')
        .select('especie_id,especies(nombre)')
        .eq('punto_id', punto);
    return [
      for (final fila in filas)
        {
          'id': fila['especie_id'],
          'nombre':
              (fila['especies'] as Map<String, dynamic>?)?['nombre'] ??
              'Especie sin nombre',
        },
    ];
  }

  Future<void> asociarEspecie(String punto, String especie) async {
    await _cliente
        .from('puntos_especies')
        .insert({'punto_id': punto, 'especie_id': especie})
        .select('especie_id')
        .single();
  }

  Future<void> desvincularEspecie(String punto, String especie) async {
    await _cliente
        .from('puntos_especies')
        .delete()
        .eq('punto_id', punto)
        .eq('especie_id', especie)
        .select('especie_id')
        .single();
  }
}

String textoRegistro(ModuloAdmin modulo, FilaAdmin fila) {
  final nombre = (fila[modulo.nombre] as String?)?.trim() ?? '';
  return nombre.isEmpty ? 'Sin nombre' : nombre;
}

String mensajeGestion(Object error) => switch (error) {
  FormatException(message: final mensaje) => mensaje,
  StorageException(statusCode: '403' || '401') =>
    'Tu sesión no tiene permiso para subir la fotografía.',
  StorageException(statusCode: '413') =>
    'La fotografía supera el límite de 5 MB.',
  StorageException(statusCode: '415') =>
    'El formato de la fotografía no es compatible.',
  StorageException() =>
    'No se pudo subir la fotografía. Revisa tu conexión y vuelve a intentarlo.',
  PostgrestException(code: '23503') =>
    'El registro tiene elementos asociados o la referencia ya no existe.',
  PostgrestException(code: '23505') =>
    'Ya existe un registro con ese nombre o identificador.',
  PostgrestException(code: '42501') =>
    'Tu cuenta no tiene permiso para realizar esta operación.',
  PostgrestException(code: 'PGRST116') =>
    'El registro cambió o ya no tienes acceso. Actualiza el listado.',
  _ => 'No se pudo completar la operación. Revisa los datos o vuelve a intentarlo.',
};
