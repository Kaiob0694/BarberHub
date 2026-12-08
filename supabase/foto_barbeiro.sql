-- Foto de perfil do barbeiro (UMA por barbeiro).
-- Rode UMA vez no SQL Editor, depois do schema.sql e do fotos_barbearia.sql.

-- 1) Coluna com o endereço da foto. Só cabe uma: trocar substitui a anterior.
alter table public.barbeiros
  add column if not exists foto_url text;

-- O schema.sql só liberou a leitura de (id, barbearia_id, nome).
grant select (foto_url) on public.barbeiros to anon, authenticated;

-- 2) Grava (ou apaga, com null) a foto do barbeiro logado.
create or replace function public.definir_foto_barbeiro(p_url text)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_id bigint := public.meu_barbeiro_id();
begin
  if v_id is null then
    raise exception 'Só o barbeiro pode alterar a própria foto.';
  end if;
  -- Só aceita arquivo que esteja na pasta deste barbeiro.
  if p_url is not null
     and p_url not like '%/storage/v1/object/public/barbeiros/' || v_id || '/%' then
    raise exception 'Foto inválida.';
  end if;
  update public.barbeiros set foto_url = p_url where id = v_id;
end
$$;

revoke execute on function public.definir_foto_barbeiro(text) from public, anon;
grant execute on function public.definir_foto_barbeiro(text) to authenticated;

-- 3) Pasta (bucket) pública para leitura; até 5 MB por foto, só imagens.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('barbeiros', 'barbeiros', true, 5242880,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = true,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 4) Cada barbeiro só envia/apaga arquivos dentro da própria pasta
--    (o caminho é "<id do barbeiro>/<arquivo>").
drop policy if exists "barbeiro envia a propria foto" on storage.objects;
create policy "barbeiro envia a propria foto" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'barbeiros'
    and (storage.foldername(name))[1] = public.meu_barbeiro_id()::text
  );

drop policy if exists "barbeiro apaga a propria foto" on storage.objects;
create policy "barbeiro apaga a propria foto" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'barbeiros'
    and (storage.foldername(name))[1] = public.meu_barbeiro_id()::text
  );
