begin;
alter policy catalogo_lectura on storage.objects
  to authenticated
  using (
    bucket_id = 'catalogo'
    and (select privado.activo())
    and (
      exists (
        select 1 from public.imagenes_productos i
        join public.productos p on p.id = i.producto_id
        join public.categorias_productos c on c.id = p.categoria_id
        where i.ruta = storage.objects.name and p.publicado and c.publicado
      )
      or exists (
        select 1 from public.promociones o
        join public.productos p on p.id = o.producto_id
        join public.categorias_productos c on c.id = p.categoria_id
        where o.banner_path = storage.objects.name
          and o.publicado and p.publicado and c.publicado
          and now() between o.inicio and o.fin
      )
      or exists (
        select 1 from public.especies e
        where e.imagen_path = storage.objects.name and e.publicado
      )
      or exists (
        select 1 from public.puntos_pesca p
        where p.imagen_path = storage.objects.name and p.publicado
      )
      or exists (
        select 1 from public.consejos t
        join public.categorias_consejos c on c.id = t.categoria_id
        where t.imagen_path = storage.objects.name and t.publicado and c.publicado
      )
    )
  );
commit;
