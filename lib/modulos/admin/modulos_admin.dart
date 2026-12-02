import 'package:flutter/material.dart';

enum TipoCampoAdmin {
  texto,
  largo,
  entero,
  positivo,
  precio,
  referencia,
  fecha,
  latitud,
  longitud,
  estado,
}

enum ReferenciaAdmin {
  categoriasProducto('categorias_productos'),
  productos('productos'),
  categoriasConsejo('categorias_consejos'),
  especies('especies');

  const ReferenciaAdmin(this.tabla);
  final String tabla;
}

enum ModoGestion { catalogo, reportes, consulta }

class CampoGestion {
  const CampoGestion(
    this.clave,
    this.etiqueta, {
    this.tipo = TipoCampoAdmin.texto,
    this.obligatorio = false,
    this.inicial,
    this.referencia,
  });

  final String clave, etiqueta;
  final TipoCampoAdmin tipo;
  final bool obligatorio;
  final String? inicial;
  final ReferenciaAdmin? referencia;
}

enum ModuloAdmin {
  productos(
    'Productos',
    Icons.inventory_2_outlined,
    'productos',
    [
      CampoGestion('nombre', 'Nombre del producto', obligatorio: true),
      CampoGestion(
        'categoria_id',
        'Categoría',
        tipo: TipoCampoAdmin.referencia,
        referencia: ReferenciaAdmin.categoriasProducto,
        obligatorio: true,
      ),
      CampoGestion('marca', 'Marca'),
      CampoGestion('modelo', 'Modelo'),
      CampoGestion('sku', 'SKU'),
      CampoGestion(
        'precio',
        'Precio MXN',
        tipo: TipoCampoAdmin.precio,
        obligatorio: true,
      ),
      CampoGestion(
        'existencias',
        'Existencias',
        tipo: TipoCampoAdmin.positivo,
        obligatorio: true,
        inicial: '0',
      ),
      CampoGestion('descripcion', 'Descripción', tipo: TipoCampoAdmin.largo),
    ],
    avisoEliminar: 'Se eliminará el producto y sus promociones e imágenes asociadas del catálogo.',
  ),
  categorias(
    'Categorías',
    Icons.grid_view_rounded,
    'categorias_productos',
    [
      CampoGestion('nombre', 'Nombre de categoría', obligatorio: true),
      CampoGestion('descripcion', 'Descripción', tipo: TipoCampoAdmin.largo),
      CampoGestion(
        'orden',
        'Orden de presentación',
        tipo: TipoCampoAdmin.entero,
        obligatorio: true,
        inicial: '0',
      ),
    ],
    orden: 'orden',
    avisoEliminar: 'Solo se puede eliminar una categoría que no tenga productos asociados.',
  ),
  promociones(
    'Promociones',
    Icons.local_offer_outlined,
    'promociones',
    [
      CampoGestion('titulo', 'Título de promoción', obligatorio: true),
      CampoGestion(
        'producto_id',
        'Producto',
        tipo: TipoCampoAdmin.referencia,
        referencia: ReferenciaAdmin.productos,
        obligatorio: true,
      ),
      CampoGestion(
        'precio_oferta',
        'Precio de oferta MXN',
        tipo: TipoCampoAdmin.precio,
        obligatorio: true,
      ),
      CampoGestion(
        'inicio',
        'Inicio',
        tipo: TipoCampoAdmin.fecha,
        obligatorio: true,
      ),
      CampoGestion('fin', 'Fin', tipo: TipoCampoAdmin.fecha, obligatorio: true),
      CampoGestion(
        'orden',
        'Orden de presentación',
        tipo: TipoCampoAdmin.entero,
        obligatorio: true,
        inicial: '0',
      ),
    ],
    nombre: 'titulo',
    orden: 'orden',
  ),
  especies(
    'Especies',
    Icons.set_meal_outlined,
    'especies',
    [
      CampoGestion('nombre', 'Nombre de la especie', obligatorio: true),
      CampoGestion('nombre_cientifico', 'Nombre científico'),
      CampoGestion('habitat', 'Hábitat', tipo: TipoCampoAdmin.largo),
      CampoGestion('descripcion', 'Descripción', tipo: TipoCampoAdmin.largo),
      CampoGestion(
        'recomendaciones',
        'Recomendaciones',
        tipo: TipoCampoAdmin.largo,
      ),
    ],
    avisoEliminar: 'El nombre libre de las capturas se conserva. Se eliminarán las asociaciones de esta especie con puntos de pesca.',
  ),
  puntos(
    'Puntos de pesca',
    Icons.place_outlined,
    'puntos_pesca',
    [
      CampoGestion('nombre', 'Nombre del punto', obligatorio: true),
      CampoGestion(
        'latitud',
        'Latitud',
        tipo: TipoCampoAdmin.latitud,
        obligatorio: true,
      ),
      CampoGestion(
        'longitud',
        'Longitud',
        tipo: TipoCampoAdmin.longitud,
        obligatorio: true,
      ),
      CampoGestion('descripcion', 'Descripción', tipo: TipoCampoAdmin.largo),
    ],
    avisoEliminar:
        'Se eliminarán también las asociaciones de este punto con especies.',
  ),
  consejos(
    'Consejos',
    Icons.menu_book_outlined,
    'consejos',
    [
      CampoGestion('titulo', 'Título del consejo', obligatorio: true),
      CampoGestion(
        'categoria_id',
        'Categoría',
        tipo: TipoCampoAdmin.referencia,
        referencia: ReferenciaAdmin.categoriasConsejo,
        obligatorio: true,
      ),
      CampoGestion('resumen', 'Resumen', tipo: TipoCampoAdmin.largo),
      CampoGestion('contenido', 'Contenido', tipo: TipoCampoAdmin.largo),
    ],
    nombre: 'titulo',
    avisoEliminar: 'Se quitará el consejo de los favoritos que lo incluyan.',
  ),
  categoriasConsejos(
    'Categorías de consejos',
    Icons.folder_outlined,
    'categorias_consejos',
    [
      CampoGestion('nombre', 'Nombre de categoría', obligatorio: true),
      CampoGestion('descripcion', 'Descripción', tipo: TipoCampoAdmin.largo),
      CampoGestion(
        'orden',
        'Orden de presentación',
        tipo: TipoCampoAdmin.entero,
        obligatorio: true,
        inicial: '0',
      ),
    ],
    orden: 'orden',
    avisoEliminar:
        'Solo se puede eliminar una categoría que no tenga consejos asociados.',
  ),
  usuarios(
    'Usuarios',
    Icons.people_outline,
    'perfiles',
    [],
    modo: ModoGestion.consulta,
    datosLectura: ['rol', 'activo', 'creado_en'],
  ),
  reportes(
    'Reportes',
    Icons.description_outlined,
    'reportes',
    [
      CampoGestion(
        'estado',
        'Estado',
        tipo: TipoCampoAdmin.estado,
        obligatorio: true,
      ),
      CampoGestion('respuesta', 'Respuesta', tipo: TipoCampoAdmin.largo),
    ],
    nombre: 'titulo',
    orden: 'creado_en',
    modo: ModoGestion.reportes,
    datosLectura: ['descripcion', 'creado_en'],
  );

  const ModuloAdmin(
    this.titulo,
    this.icono,
    this.tabla,
    this.campos, {
    this.nombre = 'nombre',
    this.orden = 'nombre',
    this.modo = ModoGestion.catalogo,
    this.datosLectura = const [],
    this.avisoEliminar = 'Esta acción elimina el registro de forma permanente.',
  });

  final String titulo, tabla, orden, nombre, avisoEliminar;
  final IconData icono;
  final List<CampoGestion> campos;
  final List<String> datosLectura;
  final ModoGestion modo;

  String? get columnaFoto => switch (this) {
    promociones => 'banner_path',
    especies || puntos || consejos => 'imagen_path',
    _ => null,
  };

  bool get admiteFotos => this == productos || columnaFoto != null;
  bool get publicable => modo == ModoGestion.catalogo;
  String get seleccion => {
    'id',
    nombre,
    if (publicable) 'publicado',
    ...campos.map((campo) => campo.clave),
    ...datosLectura,
    ?columnaFoto,
  }.join(',');
}

enum EstadoReporte {
  pendiente('Pendiente'),
  enRevision('En revisión', 'en_revision'),
  resuelto('Resuelto');

  const EstadoReporte(this.etiqueta, [this.codigo = '']);

  final String etiqueta, codigo;
  String get valor => codigo.isEmpty ? name : codigo;

  static String etiquetaDe(Object? dato) =>
      values.where((estado) => estado.valor == dato).firstOrNull?.etiqueta ??
      'Estado desconocido';
}
