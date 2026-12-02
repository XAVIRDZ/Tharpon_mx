alter table public.configuracion
  add column whatsapp_pais text not null default '52',
  add column whatsapp_activo boolean not null default false,
  add column whatsapp_mensaje text not null default '',
  add column publicado boolean not null default true,
  add constraint configuracion_whatsapp_pais check (whatsapp_pais ~ '^[1-9][0-9]{0,2}$'),
  add constraint configuracion_whatsapp_mensaje check (char_length(whatsapp_mensaje) <= 500),
  add constraint configuracion_whatsapp_activo check (
    not whatsapp_activo or (
      whatsapp is not null and whatsapp ~ '^[+][1-9][0-9]{9,14}$'
      and starts_with(whatsapp, '+' || whatsapp_pais)
      and (whatsapp_pais <> '52' or whatsapp ~ '^[+]52[1-9][0-9]{9}$')
    )
  );

alter policy lectura on public.configuracion
  using ((select privado.activo()) and publicado);
