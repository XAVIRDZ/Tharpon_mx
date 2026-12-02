begin;
alter policy catalogo_lectura on storage.objects
  to authenticated
  using (
    bucket_id = 'catalogo'
    and ((select privado.activo()) or (select privado.es_admin()))
  );
commit;
