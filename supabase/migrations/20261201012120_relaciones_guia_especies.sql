create table public.especies_consejos (
  especie_id uuid not null references public.especies(id) on delete cascade,
  consejo_id uuid not null references public.consejos(id) on delete cascade,
  primary key (especie_id, consejo_id)
);

create table public.especies_categorias_equipo (
  especie_id uuid not null references public.especies(id) on delete cascade,
  categoria_id uuid not null references public.categorias_productos(id) on delete cascade,
  primary key (especie_id, categoria_id)
);

create index especies_consejos_consejo_idx on public.especies_consejos (consejo_id);
create index especies_categorias_equipo_categoria_idx on public.especies_categorias_equipo (categoria_id);

alter table public.especies_consejos enable row level security;
alter table public.especies_categorias_equipo enable row level security;
revoke all on public.especies_consejos, public.especies_categorias_equipo from public, anon, authenticated;
grant select, insert, delete on public.especies_consejos, public.especies_categorias_equipo to authenticated;

create policy lectura on public.especies_consejos for select to authenticated using (
  (select privado.activo())
  and exists (select 1 from public.especies e where e.id = especie_id and e.publicado)
  and exists (
    select 1 from public.consejos c join public.categorias_consejos cc on cc.id = c.categoria_id
    where c.id = consejo_id and c.publicado and cc.publicado
  )
);

create policy lectura on public.especies_categorias_equipo for select to authenticated using (
  (select privado.activo())
  and exists (select 1 from public.especies e where e.id = especie_id and e.publicado)
  and exists (select 1 from public.categorias_productos c where c.id = categoria_id and c.publicado)
);

create policy admin on public.especies_consejos for all to authenticated
  using ((select privado.es_admin())) with check ((select privado.es_admin()));
create policy admin on public.especies_categorias_equipo for all to authenticated
  using ((select privado.es_admin())) with check ((select privado.es_admin()));
