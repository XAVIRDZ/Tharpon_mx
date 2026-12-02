import { createHash } from 'node:crypto';
import { writeFileSync } from 'node:fs';
import assert from 'node:assert/strict';

const [salida] = process.argv.slice(2);
assert(salida, 'Indica la ruta del archivo SQL local.');
const fecha = '2026-12-01';
const conanp = 'https://simec.conanp.gob.mx/informacion/ficha/118';
const playas = 'https://www.gob.mx/cms/uploads/attachment/file/962383/Campeche.pdf#page=2';
const inegi = 'https://www.inegi.org.mx/app/biblioteca/ficha.html?upc=889463854449';
const fauna = 'https://www.scielo.org.mx/scielo.php?pid=S2007-33642015000200297&script=sci_arttext';
const programa = 'https://www.conanp.gob.mx/que_hacemos/pdf/programas_manejo/lagunaterminos.pdf';
const permiso = 'https://www.gob.mx/conapesca/documentos/conapesca-01-016-pesca-deportivo-recreativa?state=published';
const litoral = 'https://abm.ojs.inecol.mx/index.php/abm/article/download/57/108?inline=1';
const dms = ([d, m, s]) => +(d + m / 60 + s / 3600).toFixed(7);
const fotoIsla = 'asset:contenido/laguna_terminos/fotos_mapa/isla-aguada.jpg';
const borradores = [
  ['manigua', 'Playa Manigua', [18,37,49.4], [91,49,3.8], 'Litoral urbano de Ciudad del Carmen.', 'Acceso exacto y fotografía con licencia pendientes.'],
  ['norte', 'Playa Norte', [18,39,53.2], [91,49,58.5], 'Franja del Golfo en Ciudad del Carmen. La coordenada corresponde al sitio Norte I del informe, no a un acceso.', 'Confirmar los límites del sector de protección ambiental y el acceso antes de publicar.', 'https://www.diariooficial.segob.gob.mx/abrirPDF.php?anio=2022&archivo=09082022-MAT.pdf&repo=repositorio%2F#page=9'],
  ['bahamitas', 'Playa Bahamitas', [18,41,30.7], [91,42,45.1], 'Bahía arenosa de Isla del Carmen descrita por Turismo de Campeche.', 'Confirmar acceso al punto exacto y fotografía autorizada.', 'https://campeche.travel/packages/playa-bahamitas/'],
  ['puerto-real', 'Playa Puerto Real', [18,46,40.1], [91,31,49], 'Extremo oriental de Isla del Carmen, cerca del intercambio con la laguna.', 'Confirmar acceso costero y fotografía autorizada. Mantener distancia del canal y la infraestructura vial.', litoral],
  ['viaducto', 'Playa Viaducto', [18,59,9.3], [91,12,1.7], 'Referencia costera del sitio de muestreo del municipio de Carmen.', 'Acceso exacto, fauna puntual y fotografía con licencia pendientes.'],
  ['zacatal', 'Zacatal · Boca del Carmen', [18,37,49.9], [91,49,44], 'Canal estuarino de intercambio entre la laguna y el Golfo. La coordenada corresponde al muestreo junto al puente.', 'El puente es infraestructura vial. Pendiente confirmar una alternativa terrestre autorizada de observación.', 'https://link.springer.com/article/10.1007/s12237-024-01337-8'],
  ['sabancuy', 'Litoral de Sabancuy', [18,59,35], [91,11,8.3], 'Sector costero próximo a un sistema estuarino. La referencia corresponde a la estación de muestreo de algas bentónicas documentada en Acta Botanica Mexicana, a 0–1 m de profundidad en las campañas del estudio.', 'Acceso al sitio de muestreo sin confirmar.', litoral],
];
const registros = borradores.map(([clave, nombre, lat, lon, entorno, pendiente, fuente]) => ({
  clave, nombre, latitud: dms(lat), longitud: -dms(lon), publicado: true,
  foto: null,
  descripcion: [
    ['bahamitas', 'zacatal', 'sabancuy'].includes(clave)
      ? 'Categoría: Interés ambiental' : 'Categoría: Referencia geográfica',
    entorno,
    ifReferenciaMuestreo(clave),
    clave === 'zacatal'
      ? 'Fauna documentada en Boca del Carmen: tonina (Tursiops truncatus), registros de sector sin atribución al marcador.'
      : 'Fauna documentada a escala regional: tonina (Tursiops truncatus) en Laguna de Términos. Presencia puntual pendiente.',
    clave === 'zacatal' ? pendiente : 'Acceso al punto exacto sin confirmar.',
    'Ficha informativa. Autorización de pesca deportiva sin confirmar. El marcador no es una recomendación de acceso ni de pesca.',
    'Restricciones y seguridad: consulta la zonificación vigente, los avisos marítimos y el acceso local. El punto documental no acredita permiso de pesca, navegación segura ni condiciones actuales del agua.',
    ifZacatal(clave),
    `Fuentes · consulta ${fecha}\n${[...new Set([clave === 'sabancuy' ? litoral : playas, inegi, conanp, programa, fauna, permiso, fuente, ['bahamitas', 'puerto-real'].includes(clave) ? 'https://sidof.segob.gob.mx/notas/5796307' : null].filter(Boolean))].join('\n')}`,
  ].filter(Boolean).join('\n\n'),
}));
function ifReferenciaMuestreo(clave) {
  return clave !== 'sabancuy'
    ? 'La coordenada identifica el sitio de muestreo histórico de COFEPRIS, no una entrada ni una evaluación actual de la calidad del agua.'
    : null;
}
function ifZacatal(clave) {
  return clave === 'zacatal'
    ? 'Fotografía preparada: panorama de ProtoplasmaKid, CC BY-SA 4.0. https://commons.wikimedia.org/wiki/File:Panorama_esf%C3%A9rico_del_Puente_El_Zacatal,_Golfo_de_M%C3%A9xico_y_Laguna_de_T%C3%A9rminos.jpg'
    : 'Fotografía de uso autorizado pendiente.';
}
registros.unshift({
  clave: 'isla-aguada',
  nombre: 'Isla Aguada · poblado costero',
  latitud: 18.7864797,
  longitud: -91.4914495,
  publicado: true,
  foto: fotoIsla,
  descripcion: [
    'Categoría: Interés ambiental',
    'Referencia del poblado costero entre la laguna y el Golfo. El marcador corresponde al centro cartográfico de la localidad; la foto muestra su malecón.',
    'Entorno y fauna: litoral próximo a manglares y ambientes someros. CONANP documenta avistamientos regionales de tonina (Tursiops truncatus), tortugas marinas y aves. El marcador no representa un avistamiento puntual.',
    'Acceso: Visit México documenta la conexión del poblado por carretera. Condiciones actuales de acceso y autorización de pesca deportiva sin confirmar. Ficha informativa, sin recomendación de acceso ni de pesca.',
    'Restricciones y seguridad: el área está sujeta al programa de manejo de Laguna de Términos. Respeta cierres, avisos costeros y zonas de fauna. Referencia de observación, sin autorización de pesca documentada.',
    'Fotografía: Malecón Isla Aguada, panza.rayada / Wikimedia Commons / CC BY-SA 3.0. Versión reducida por Commons.\nhttps://creativecommons.org/licenses/by-sa/3.0/\nhttps://commons.wikimedia.org/wiki/File:Malec%C3%B3n_Isla_Aguada_-_panoramio.jpg',
    `Fuentes · consulta ${fecha}\nhttps://www.openstreetmap.org/node/289578921\nhttps://visitmexico.com/es/destino/1939/isla-aguada\nhttps://descubreanp.conanp.gob.mx/es/conanp/ANP?suri=93\n${inegi}\n${programa}\n${fauna}\n${permiso}`,
  ].join('\n\n'),
});

const literal = (s) => s == null ? 'null' : `'${s.replaceAll("'", "''")}'`;
function uuid(clave) {
  const h = createHash('sha256').update(`tharpon-mapa-costero:${clave}`).digest('hex');
  return `${h.slice(0,8)}-${h.slice(8,12)}-8${h.slice(13,16)}-8${h.slice(17,20)}-${h.slice(20,32)}`;
}
writeFileSync(salida, `begin;
set local standard_conforming_strings = on;
select pg_advisory_xact_lock(hashtext('tharpon:mapa-costero'));
${registros.map((r) => `update public.puntos_pesca
set descripcion = ${literal(r.descripcion)}, latitud = ${r.latitud}, longitud = ${r.longitud}, publicado = ${r.publicado}
where id = ${literal(uuid(r.clave))} and nombre = ${literal(r.nombre)};`).join('\n')}
commit;\n`);
