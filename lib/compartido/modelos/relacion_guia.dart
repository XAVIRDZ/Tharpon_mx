enum RelacionGuia {
  consejos('especies_consejos', 'consejo_id', 'Consejos relacionados'),
  equipo('especies_categorias_equipo', 'categoria_id', 'Categorías de equipo');

  const RelacionGuia(this.tabla, this.columna, this.titulo);

  final String tabla, columna, titulo;
}

Set<String> referenciasEditoriales(String recomendaciones, RelacionGuia tipo) {
  final secciones = recomendaciones.split('\n\n');
  final prefijo = '${tipo.titulo}\n';
  final seccion = secciones
      .where((texto) => texto.startsWith(prefijo))
      .firstOrNull;
  if (seccion == null) return {};
  return seccion
      .substring(prefijo.length)
      .split(RegExp(r'\n| · '))
      .map((nombre) => nombre.trim().toLowerCase())
      .where((nombre) => nombre.isNotEmpty)
      .toSet();
}
