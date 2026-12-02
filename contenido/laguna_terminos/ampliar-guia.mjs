import { readFileSync, writeFileSync } from 'node:fs';
import { createHash } from 'node:crypto';
import assert from 'node:assert/strict';

const leer = (archivo) => JSON.parse(readFileSync(new URL(archivo, import.meta.url), 'utf8'));
const inventario = leer('inventario_importacion.json');
const anterior = leer('consejos.json');
const { consulta, fuentes, especies } = leer('equipo_educativo.json');
const [salida] = process.argv.slice(2);
assert(salida);
assert.equal(Object.keys(especies).length, 12);
const sql = (texto) => `'${texto.replaceAll("'", "''")}'`;
const bloque = (titulo, texto) => `${titulo}\n${texto}`;
const bibliografia = (urls) => bloque(`Fuentes · consulta ${consulta}`, [...new Set(urls)].join('\n'));
const uid = (clave) => {
  const h = createHash('sha256').update(`tharpon-educacion:${clave}`).digest('hex');
  return `${h.slice(0,8)}-${h.slice(8,12)}-8${h.slice(13,16)}-8${h.slice(17,20)}-${h.slice(20,32)}`;
};
const categorias = ['Caña', 'Carrete', 'Línea', 'Líder', 'Señuelos', 'Accesorios'];
const tecnica = inventario.categorias.find((c) => c.nombre === 'Técnicas');
assert(tecnica);
const inserciones = [];
for (const especie of inventario.especies) {
  const [cana, carrete, linea, lider, senuelos, accesorios, metodo, ...extras] = especies[especie.cientifico];
  const equipo = [cana, carrete, linea, lider, senuelos, accesorios];
  assert(equipo.every(Boolean) && metodo);
  const ficha = `https://www.fishbase.se/summary/${especie.cientifico.replace(' ', '-')}.html`;
  const referencias = bibliografia([ficha, ...extras, ...fuentes]);
  const contenido = [
    bloque('Equipo educativo', equipo.map((v, i) => `${categorias[i]}: ${v}`).join('\n')),
    bloque('Técnicas por especie', metodo),
    referencias,
  ].join('\n\n');
  const consejoId = uid(especie.cientifico);
  const titulo = `${especie.nombre} · Comportamiento y técnica`;
  inserciones.push(`
update public.especies
set recomendaciones = concat_ws(E'\\n\\n', nullif(recomendaciones,''), ${sql(contenido)})
where id = ${sql(especie.id)} and nombre_cientifico = ${sql(especie.cientifico)}
  and strpos(coalesce(recomendaciones,''), E'Equipo educativo\\n') = 0;
insert into public.consejos (id, categoria_id, titulo, resumen, contenido, publicado)
select ${sql(consejoId)}, id, ${sql(titulo)}, ${sql(metodo.split('. ')[0] + '.')},
  ${sql([metodo, referencias].join('\n\n'))}, publicado
from public.categorias_consejos where nombre = ${sql(tecnica.nombre)}
  and not exists (select 1 from public.consejos where titulo = ${sql(titulo)})
on conflict (id) do nothing;
insert into public.especies_consejos (especie_id, consejo_id)
select e.id, c.id from public.especies e, public.consejos c
where e.id = ${sql(especie.id)} and c.id = ${sql(consejoId)}
on conflict do nothing;`);
}
const ampliaciones = {
  equilibrio: ['Una caña se describe por potencia, acción y rango de lance. La potencia expresa cuánto esfuerzo requiere flexionarla; la acción describe en qué zona se curva. La bobina fija facilita el aprendizaje, mientras la giratoria exige controlar la salida de línea. El monofilamento suele estirarse más que el trenzado. El líder es el tramo terminal y se elige por roce, flexibilidad y facilidad de unión.', fuentes.slice(0, 2)],
  linea: ['Compara un vinilo flexible, un señuelo duro con babero y un jig lastrado. El vinilo permite imitar peces o crustáceos; el babero modifica la profundidad durante la recuperación, y el jig combina peso y perfil. Prueba el movimiento desde un lugar seguro y usa el peso mínimo que permita controlar la presentación sin arrastrarla por vegetación.', [fuentes[0]]],
  'permiso-check': ['El lance recupera un señuelo mediante recogida; una presentación vertical controla su profundidad bajo el punto de descenso, y la pesca con mosca emplea el peso de la línea para transportar la imitación. Estudia las diferencias antes de escoger equipo. Su uso en cada zona depende de la normativa mexicana y de las condiciones del sitio.', [fuentes[0], 'https://dof.gob.mx/normasOficiales.php?codp=5256&view=si']],
  estacion: ['Separa nivel, corriente y oleaje. La tabla mareográfica predice el nivel en una estación; el viento y la geometría de una boca pueden alterar la corriente observada. Revisa también ráfagas, visibilidad y avisos. Si el acceso, el regreso o la comunicación son inciertos, aplaza la actividad.', [fuentes[3], 'https://diredimoat.semar.gob.mx/oceanografia/VentaPublicacionesOceanograficas.html']],
  herramientas: ['Mantén protegidas las puntas durante el transporte, y practica en tierra sin anzuelos antes de lanzar cerca de otras personas. Si la normativa y la modalidad lo permiten, considera un anzuelo sencillo para facilitar el manejo. Ten preparado el cortalíneas y evita manipular directamente peces con espinas.', [fuentes[2]]],
};
for (const [clave, [texto, refs]] of Object.entries(ampliaciones)) {
  const [, titulo] = Object.values(anterior).flat().find(([id]) => id === clave);
  const fila = inventario.consejos.find((c) => c.titulo === titulo);
  assert(fila);
  const nuevo = [bloque('Ampliación educativa', texto), bibliografia(refs)].join('\n\n');
  inserciones.push(`
update public.consejos set contenido = concat_ws(E'\\n\\n', nullif(contenido,''), ${sql(nuevo)})
where id = ${sql(fila.id)} and strpos(coalesce(contenido,''), E'Ampliación educativa\\n') = 0;`);
}
writeFileSync(salida, `begin;\nset local standard_conforming_strings = on;\n${inserciones.join('\n')}\ncommit;\n`);
