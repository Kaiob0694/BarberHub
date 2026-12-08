-- Fotos das barbearias. Rode UMA vez no SQL Editor, depois do
-- schema.sql e do cadastrar_barbearia.sql.

-- 1) Coluna com os endereços das fotos (a primeira é a capa).
alter table public.barbearias
  add column if not exists fotos text[] not null default '{}';

-- 2) Id da barbearia da conta logada (vazio se for cliente).
create or replace function public.minha_barbearia_id() returns bigint
language sql stable security definer set search_path = ''
as $$ select barbearia_id from public.barbeiros where usuario_id = auth.uid() $$;

-- 3) Grava a lista de fotos da barbearia do barbeiro logado.
create or replace function public.definir_fotos_barbearia(p_urls text[])
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_id bigint := public.minha_barbearia_id();
begin
  if v_id is null then
    raise exception 'Só o barbeiro da barbearia pode alterar as fotos.';
  end if;
  if coalesce(cardinality(p_urls), 0) > 8 then
    raise exception 'Use no máximo 8 fotos.';
  end if;
  -- Só aceita arquivos que estejam na pasta desta barbearia.
  if exists (
    select 1 from unnest(p_urls) u
    where u not like '%/storage/v1/object/public/barbearias/' || v_id || '/%'
  ) then
    raise exception 'Foto inválida.';
  end if;
  update public.barbearias set fotos = coalesce(p_urls, '{}') where id = v_id;
end
$$;

revoke execute on function public.minha_barbearia_id(), public.definir_fotos_barbearia(text[])
  from public, anon;
grant execute on function public.minha_barbearia_id(), public.definir_fotos_barbearia(text[])
  to authenticated;

-- 4) Pasta (bucket) pública para leitura; até 5 MB por foto, só imagens.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('barbearias', 'barbearias', true, 5242880,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = true,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 5) Cada barbeiro só envia/apaga arquivos dentro da pasta da própria barbearia
--    (o caminho é "<id da barbearia>/<arquivo>").
drop policy if exists "barbeiro envia fotos da sua barbearia" on storage.objects;
create policy "barbeiro envia fotos da sua barbearia" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'barbearias'
    and (storage.foldername(name))[1] = public.minha_barbearia_id()::text
  );

drop policy if exists "barbeiro apaga fotos da sua barbearia" on storage.objects;
create policy "barbeiro apaga fotos da sua barbearia" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'barbearias'
    and (storage.foldername(name))[1] = public.minha_barbearia_id()::text
  );
