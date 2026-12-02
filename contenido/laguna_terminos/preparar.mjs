import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';
import assert from 'node:assert/strict';

const leer = (nombre) => JSON.parse(
  readFileSync(new URL(nombre, import.meta.url), 'utf8').replace(/^\uFEFF/, ''),
);
const { consulta, fuentes, zonas, especies } = leer('catalogo.json');
const evidencia = leer('evidencia.json');
const categorias = leer('consejos.json');
const articulos = Object.values(categorias).flat();
const titulos = new Map(articulos.map(([id, titulo]) => [id, titulo]));
const licencias = {
  'cc0': ['CC0 1.0', 'https://creativecommons.org/publicdomain/zero/1.0/'],
  'cc-by': ['CC BY 4.0', 'https://creativecommons.org/licenses/by/4.0/'],
  'cc-by-sa': ['CC BY-SA 4.0', 'https://creativecommons.org/licenses/by-sa/4.0/'],
};
const equipo = new Set([
  'Cañas', 'Líneas y sedales', 'Carretes', 'Señuelos', 'Anzuelos',
  'Accesorios', 'Almacenamiento', 'Ropa y protección', 'Mantenimiento',
]);
const rutaFoto = (foto) => `guia/laguna-terminos/v1/${foto.archivo}`;
const huellas = new Map();
const registro = (r) => `https://www.gbif.org/occurrence/${r.key}`;

assert(especies.length >= 12 && especies.length <= 20);
assert.equal(evidencia.length, especies.length);
assert.equal(new Set(especies.map((e) => e.cientifico)).size, especies.length);
assert.equal(articulos.length, 30);
assert.equal(titulos.size, 30);
assert.equal(new Set(titulos.values()).size, 30);
assert.equal(Object.keys(categorias).length, 6);
const geo = new Map(zonas.map((z) => [`${z[2]},${z[3]}`, z]));
assert.equal(geo.size, zonas.length);
const porEspecie = new Map();
const porZona = new Map(zonas.map(([clave]) => [clave, []]));
for (const especie of especies) {
  const { cientifico, consejos, equipo: etiquetas } = especie;
  assert(consejos.every((id) => titulos.has(id)));
  assert(etiquetas.every((nombre) => equipo.has(nombre)));
  const { registros, foto } = evidencia.find((dato) => dato.especie === cientifico);
  assert(registros.length > 0 && licencias[foto.licencia] && foto.autor);
  assert.match(foto.archivo, /^[a-z]+-[a-z]+\.jpg$/);
  const bytes = readFileSync(new URL(`fotos/${foto.archivo}`, import.meta.url));
  assert(bytes[0] === 0xff && bytes[1] === 0xd8 && bytes.length < 5_242_880);
  huellas.set(foto.archivo, {
    bytes: bytes.length,
    md5: createHash('md5').update(bytes).digest('hex'),
    sha256: createHash('sha256').update(bytes).digest('hex'),
  });
  const zonasVerificadas = registros.map((r) => {
    const zona = geo.get(`${r.decimalLatitude},${r.decimalLongitude}`);
    assert(zona && Number.isInteger(r.key));
    porZona.get(zona[0]).push([especie, r]);
    return zona;
  });
  assert.equal(new Set(zonasVerificadas).size, registros.length);
  porEspecie.set(cientifico, { registros, foto, zonasVerificadas });
}
assert([...porZona.values()].every((lista) => lista.length > 0));

const [modo, salida] = process.argv.slice(2);
assert([undefined, '--fotos', '--simular', '--preparar-importacion', '--cargar-contenido', '--publicar-fotos', '--relaciones', '--plan-local'].includes(modo));
if (!modo) {
  console.log(`${especies.length} especies, ${articulos.length} artículos, ${zonas.length} zonas, ${porZona.values().reduce((n, a) => n + a.length, 0)} vínculos`);
  process.exit(0);
}
assert(salida || modo === '--plan-local', 'Indica la ruta de salida.');
if (modo === '--fotos') {
  writeFileSync(salida, JSON.stringify(evidencia.map(({ especie, foto }) => ({
    especie,
    ...foto,
    destino: rutaFoto(foto),
    licenciaUrl: licencias[foto.licencia][1],
    fuente: `https://www.inaturalist.org/photos/${foto.id}`,
    consulta,
    ...huellas.get(foto.archivo),
  })), null, 2) + '\n');
  process.exit(0);
}

const literal = (valor) => {
  if (typeof valor === 'number') {
    assert(Number.isFinite(valor));
    return String(valor);
  }
  assert(!valor.includes('$tharpon$'));
  return `'${valor.replaceAll("'", "''")}'`;
};
const id = (clave) => {
  const h = createHash('sha256').update(`tharpon:laguna-terminos:${clave}`).digest('hex');
  return `${h.slice(0, 8)}-${h.slice(8, 12)}-8${h.slice(13, 16)}-8${h.slice(17, 20)}-${h.slice(20, 32)}`;
};
const ref = (clave) => {
  assert(fuentes[clave], `Fuente desconocida: ${clave}`);
  return fuentes[clave];
};
const registrosSql = [];
const publicacionesSql = [];
const planLocal = [];
const normal = (columna, valor) => `lower(btrim(${columna})) = lower(btrim(${literal(valor)}))`;
function agregar(tabla, clave, coincide, campos, antes = '', publicado = 'false') {
  const uuid = literal(id(clave));
  registrosSql.push(`
  select array_agg(id) into coincidencias from public.${tabla}
    where id = ${uuid} or (${coincide});
  if coalesce(cardinality(coincidencias), 0) > 1 then
    raise exception 'Identidad ambigua: %', ${literal(clave)};
  end if;
  encontrado := coincidencias[1];
  if encontrado is null then
    ${antes}
    insert into public.${tabla} (id, ${Object.keys(campos).join(', ')}, publicado)
      values (${uuid}, ${Object.values(campos).join(', ')}, ${publicado});
    encontrado := ${uuid};
  end if;
  insert into guia_ids values (${literal(clave)}, encontrado);`);
}
const texto = (campos) => Object.fromEntries(
  Object.entries(campos).map(([clave, valor]) => [clave, literal(valor)]),
);
const seccion = (titulo, cuerpo) => `${titulo}\n${cuerpo}`;
const refs = (urls) => seccion(`Fuentes · consulta ${consulta}`, [...new Set(urls)].join('\n'));
const acceso = 'Referencia ambiental dentro del APFF Laguna de Términos. Es un centroide científico, sin verificación como acceso público, desembarque o zona autorizada para pescar. Consulta la zonificación y las condiciones con CONANP y las autoridades marítimas. No uses el marcador para navegación.';
for (const [categoria, filas] of Object.entries(categorias)) {
  agregar('categorias_consejos', `categoria/${categoria}`, normal('nombre', categoria), texto({ nombre: categoria }), '', modo === '--cargar-contenido' ? 'true' : 'false');
  const categoriaId = `(select id from guia_ids where clave = ${literal(`categoria/${categoria}`)})`;
  for (const [clave, titulo, cuerpo, ...fuentesArticulo] of filas) {
    const relacionadas = especies.filter((e) => e.consejos.includes(clave)).map((e) => e.nombre);
    agregar('consejos', `consejo/${clave}`, normal('titulo', titulo), {
      ...texto({
        titulo,
        resumen: cuerpo.slice(0, cuerpo.indexOf('. ') + 1),
        contenido: [
          cuerpo,
          ifRelacionadas(relacionadas),
          refs(fuentesArticulo.map(ref)),
        ].filter(Boolean).join('\n\n'),
      }),
      categoria_id: categoriaId,
    }, '', modo === '--cargar-contenido'
      ? `(select publicado from public.categorias_consejos where id = ${categoriaId})`
      : 'false');
  }
}
function ifRelacionadas(nombres) {
  return nombres.length ? seccion('Especies relacionadas', nombres.join(' · ')) : '';
}
for (const e of especies) {
  const { foto, registros, zonasVerificadas } = porEspecie.get(e.cientifico);
  const [licencia, enlaceLicencia] = licencias[foto.licencia];
  const imagen = rutaFoto(foto);
  const huella = huellas.get(foto.archivo);
  const fotoExiste = `exists (
    select 1 from storage.objects
    where bucket_id = 'catalogo' and name = ${literal(imagen)}
      and metadata->>'size' = ${literal(String(huella.bytes))}
      and metadata->>'mimetype' = 'image/jpeg'
      and lower(trim(both '"' from coalesce(metadata->>'eTag', metadata->>'etag'))) = ${literal(huella.md5)}
  )`;
  const original = {
    nombre: e.nombre,
    nombre_cientifico: e.cientifico,
    descripcion: [
      e.descripcion,
      seccion('Identificación', e.identificacion),
      seccion('Comportamiento', e.comportamiento),
      seccion('Crédito de la fotografía', `${foto.autor} · ${licencia}\nhttps://www.inaturalist.org/photos/${foto.id}\n${enlaceLicencia}`),
    ].join('\n\n'),
    habitat: [
      e.habitat,
      seccion('Distribución geográfica', e.distribucion),
      seccion('Zonas documentadas', zonasVerificadas.map((z) => z[1]).join('\n')),
    ].join('\n\n'),
    recomendaciones: [
      seccion('Conservación', e.conservacion),
      seccion('Normativa', [
        'Consulta la NOM-017-PESC-1994, los avisos aplicables y el programa de manejo del APFF Laguna de Términos. La presencia documentada de la especie no acredita autorización de pesca.',
        e.norma,
      ].filter(Boolean).join(' ')),
      seccion('Categorías de equipo', e.equipo.join(' · ')),
      seccion('Consejos relacionados', e.consejos.map((clave) => titulos.get(clave)).join('\n')),
      refs([
        `https://www.fishbase.se/summary/${e.cientifico.replace(' ', '-')}.html`,
        ref('estudio'), ref('conabio'), ref('norma'), ref('manejo'), ref('permiso'),
        ...(e.norma ? [ref('carta')] : []), ...registros.map(registro),
      ]),
    ].join('\n\n'),
    imagen_path: imagen,
  };
  const publicable = {
    ...original,
    habitat: original.habitat.replace(
      seccion('Zonas documentadas', zonasVerificadas.map((z) => z[1]).join('\n')),
      seccion('Presencia regional', 'Documentada en Laguna de Términos. El mapa muestra las zonas con acceso revisado y publicadas.'),
    ),
    recomendaciones: original.recomendaciones
      .split('\n')
      .filter((linea) => !linea.startsWith('https://www.gbif.org/occurrence/'))
      .join('\n'),
  };
  const campos = texto(publicable);
  if (modo === '--plan-local') {
    const { imagen_path: _imagenAnterior, ...borrador } = original;
    const { imagen_path: _imagenPublicada, ...publicado } = publicable;
    planLocal.push({
      id: id(`especie/${e.cientifico}`),
      archivo: foto.archivo,
      ruta: imagen,
      sha256: huella.sha256,
      borrador,
      publicado,
    });
  }
  if (modo === '--cargar-contenido') {
    campos.imagen_path = `case when ${fotoExiste} then ${literal(imagen)} else null end`;
  }
  agregar('especies', `especie/${e.cientifico}`, normal('nombre_cientifico', e.cientifico), campos,
    modo === '--preparar-importacion' ? `
    if not exists (select 1 from storage.objects where bucket_id = 'catalogo' and name = ${literal(imagen)}) then
      raise exception 'Falta la fotografía en catalogo: %', ${literal(imagen)};
    end if;` : '', modo === '--cargar-contenido' ? fotoExiste : 'false');
  if (modo === '--cargar-contenido' || modo === '--publicar-fotos') {
    const revision = (datos) => createHash('md5').update([
      datos.nombre, datos.nombre_cientifico, datos.descripcion,
      datos.habitat, datos.recomendaciones,
    ].join('\u001f')).digest('hex');
    const publicar = `
  update public.especies set
    imagen_path = ${literal(imagen)},
    habitat = ${campos.habitat},
    recomendaciones = ${campos.recomendaciones},
    publicado = true
  where id = ${literal(id(`especie/${e.cientifico}`))}
    and not publicado and imagen_path is null and ${fotoExiste}
    and md5(concat_ws(chr(31), nombre, nombre_cientifico, descripcion, habitat, recomendaciones))
        in (${literal(revision(original))}, ${literal(revision(publicable))});`;
    registrosSql.push(publicar);
    publicacionesSql.push(publicar);
  }
}
if (modo === '--plan-local') {
  console.log(Buffer.from(JSON.stringify(planLocal)).toString('base64'));
  process.exit(0);
}
if (modo === '--publicar-fotos') {
  writeFileSync(salida, `begin;\nselect pg_advisory_xact_lock(hashtext('tharpon:guia-laguna-terminos'));\n${publicacionesSql.join('\n')}\ncommit;\n`);
  process.exit(0);
}
if (modo === '--relaciones') {
  const vinculos = [];
  for (const e of especies) {
    const especie = `select id from public.especies where ${normal('nombre_cientifico', e.cientifico)}`;
    for (const clave of e.consejos) {
      const consejo = `select id from public.consejos where ${normal('titulo', titulos.get(clave))}`;
      vinculos.push(`insert into public.especies_consejos (especie_id, consejo_id) select e.id, c.id from (${especie}) e cross join (${consejo}) c on conflict do nothing;`);
    }
    for (const nombre of e.equipo) {
      const categoria = `select id from public.categorias_productos where ${normal('nombre', nombre)}`;
      vinculos.push(`insert into public.especies_categorias_equipo (especie_id, categoria_id) select e.id, c.id from (${especie}) e cross join (${categoria}) c on conflict do nothing;`);
    }
  }
  writeFileSync(salida, `begin;\n${vinculos.join('\n')}\ncommit;\n`);
  process.exit(0);
}
for (const [clave, nombre, latitud, longitud, descripcion] of zonas) {
  const titulo = `Zona ambiental · ${nombre}`;
  const documentadas = porZona.get(clave);
  agregar('puntos_pesca', `zona/${clave}`, normal('nombre', titulo), texto({
    nombre: titulo,
    latitud,
    longitud,
    descripcion: [
      descripcion,
      seccion('Acceso y restricciones', acceso),
      refs([ref('estudio'), ref('gbif'), ref('conanp'), ref('manejo'), ref('decreto'), ...documentadas.map(([, r]) => registro(r))]),
    ].join('\n\n'),
  }));
  for (const [e] of documentadas) {
    registrosSql.push(`
  insert into public.puntos_especies (punto_id, especie_id)
    select p.id, e.id from guia_ids p, guia_ids e
    where p.clave = ${literal(`zona/${clave}`)} and e.clave = ${literal(`especie/${e.cientifico}`)}
    on conflict (punto_id, especie_id) do nothing;`);
  }
}
writeFileSync(salida, `-- Guia Laguna de Terminos · ${consulta} · ${modo}
begin;
set local standard_conforming_strings = on;
select pg_advisory_xact_lock(hashtext('tharpon:guia-laguna-terminos'));
create temp table guia_ids (clave text primary key, id uuid not null) on commit drop;
do $tharpon$
declare
  encontrado uuid;
  coincidencias uuid[];
begin
${registrosSql.join('\n')}
end
$tharpon$;
select split_part(clave, '/', 1) as tipo, count(*) from guia_ids group by 1 order by 1;
${modo === '--simular' ? 'rollback;' : 'commit;'}
`);
