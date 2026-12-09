-- Execute após schema.sql. O histórico usa também as reservas existentes.
begin;

create table if not exists public.avisos_agendamentos_lidos (
  agendamento_id bigint primary key references public.agendamentos (id) on delete cascade,
  lido_em timestamptz not null default now()
);

alter table public.avisos_agendamentos_lidos enable row level security;
revoke all on public.avisos_agendamentos_lidos from public, anon, authenticated;
grant select on public.avisos_agendamentos_lidos to authenticated;

drop policy if exists "barbeiro lê seus avisos" on public.avisos_agendamentos_lidos;
create policy "barbeiro lê seus avisos" on public.avisos_agendamentos_lidos
  for select to authenticated
  using (exists (
    select 1 from public.agendamentos a
    where a.id = agendamento_id and a.barbeiro_id = (select public.meu_barbeiro_id())
  ));

create index if not exists agendamentos_barbeiro_id_idx
  on public.agendamentos (barbeiro_id, id desc);

create or replace view public.avisos_agendamentos
with (security_invoker = true) as
  select a.id, a.cliente_nome, a.servico_nome, a.inicio, a.criado_em, a.status,
         (l.agendamento_id is not null) as lido
  from public.agendamentos a
  left join public.avisos_agendamentos_lidos l on l.agendamento_id = a.id
  where a.barbeiro_id = (select public.meu_barbeiro_id());

revoke all on public.avisos_agendamentos from public, anon, authenticated;
grant select on public.avisos_agendamentos to authenticated;

create or replace function public.marcar_aviso_lido(
  p_agendamento_id bigint,
  p_incluir_anteriores boolean
) returns void
language sql security definer set search_path = ''
as $$
  insert into public.avisos_agendamentos_lidos (agendamento_id)
  select a.id
  from public.agendamentos a
  where a.barbeiro_id = (select public.meu_barbeiro_id())
    and a.id <= p_agendamento_id
    and (a.id = p_agendamento_id or p_incluir_anteriores)
  on conflict (agendamento_id) do nothing
$$;

revoke execute on function public.marcar_aviso_lido(bigint, boolean) from public, anon;
grant execute on function public.marcar_aviso_lido(bigint, boolean) to authenticated;

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'avisos_agendamentos_lidos'
  ) then
    alter publication supabase_realtime add table public.avisos_agendamentos_lidos;
  end if;
end
$$;

commit;
