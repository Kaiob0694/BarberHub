-- Execute após schema.sql. O vínculo da recepção é administrado no Supabase.
begin;

create table if not exists public.recepcionistas (
  usuario_id uuid primary key references auth.users (id) on delete cascade,
  barbearia_id bigint not null references public.barbearias (id) on delete cascade
);

alter table public.recepcionistas enable row level security;
revoke all on public.recepcionistas from public, anon, authenticated;

create or replace function public.minha_barbearia_recepcao() returns bigint
language sql stable security definer set search_path = ''
as $$
  select r.barbearia_id
  from public.recepcionistas r
  where r.usuario_id = (select auth.uid())
$$;

revoke execute on function public.minha_barbearia_recepcao() from public, anon;
grant execute on function public.minha_barbearia_recepcao() to authenticated;

drop policy if exists "recepção vê agenda da barbearia" on public.agendamentos;
create policy "recepção vê agenda da barbearia" on public.agendamentos
  for select to authenticated
  using (barbearia_id = (select public.minha_barbearia_recepcao()));

create index if not exists agendamentos_barbearia_inicio_idx
  on public.agendamentos (barbearia_id, inicio);

-- Sem registro, valem os horários da barbearia. No JSON, chaves 1 a 7
-- indicam os dias de atendimento. O par é [abertura, fechamento] em minutos.
create table if not exists public.expedientes_barbeiros (
  barbeiro_id bigint primary key references public.barbeiros (id) on delete cascade,
  turnos jsonb not null check (jsonb_typeof(turnos) = 'object')
);

alter table public.expedientes_barbeiros enable row level security;
revoke all on public.expedientes_barbeiros from public, anon, authenticated;
grant select on public.expedientes_barbeiros to authenticated;

drop policy if exists "ver expedientes dos barbeiros" on public.expedientes_barbeiros;
create policy "ver expedientes dos barbeiros" on public.expedientes_barbeiros
  for select to authenticated using (true);

create or replace function public.turno_cobre_agendamento(
  p_turnos jsonb,
  p_inicio timestamp,
  p_fim timestamp
) returns boolean
language sql immutable set search_path = ''
as $$
  select coalesce(
    p_inicio >= dia + make_interval(mins => (turno ->> 0)::int)
    and p_fim <= dia + make_interval(mins => (turno ->> 1)::int),
    false
  )
  from (
    select date_trunc('day', p_inicio) as dia,
      p_turnos -> (extract(isodow from p_inicio)::int::text) as turno
  ) as expediente
$$;

revoke execute on function public.turno_cobre_agendamento(jsonb, timestamp, timestamp)
  from public, anon, authenticated;

create or replace function public.salvar_expediente_barbeiro(
  p_barbeiro_id bigint,
  p_turnos jsonb
) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_barbearia public.barbearias;
  v_dia text;
  v_turno jsonb;
  v_abre int;
  v_fecha int;
begin
  select loja.* into v_barbearia
  from public.barbeiros b
  join public.barbearias loja on loja.id = b.barbearia_id
  where b.id = p_barbeiro_id
    and b.barbearia_id = public.minha_barbearia_recepcao()
  for update of b;

  if not found then
    raise exception 'Você só pode alterar horários de barbeiros da sua unidade.';
  end if;

  if p_turnos is null then
    delete from public.expedientes_barbeiros where barbeiro_id = p_barbeiro_id;
    return;
  end if;

  if jsonb_typeof(p_turnos) <> 'object' then
    raise exception 'Informe horários válidos para os dias de trabalho.';
  end if;

  for v_dia, v_turno in select key, value from jsonb_each(p_turnos) loop
    if v_dia !~ '^[1-7]$' or jsonb_typeof(v_turno) <> 'array' then
      raise exception 'Informe horários válidos para os dias de trabalho.';
    end if;
    if jsonb_array_length(v_turno) <> 2
       or coalesce(v_turno ->> 0, '') !~ '^[0-9]{1,4}$'
       or coalesce(v_turno ->> 1, '') !~ '^[0-9]{1,4}$' then
      raise exception 'Informe horários válidos para os dias de trabalho.';
    end if;
    v_abre := (v_turno ->> 0)::int;
    v_fecha := (v_turno ->> 1)::int;
    if not (v_dia::int = any(v_barbearia.dias_abertos))
       or v_abre < v_barbearia.abre_min or v_fecha > v_barbearia.fecha_min
       or v_abre >= v_fecha then
      raise exception 'Os turnos devem ficar dentro do expediente da barbearia.';
    end if;
  end loop;

  if exists (
    select 1 from public.agendamentos a
    where a.barbeiro_id = p_barbeiro_id
      and a.status = 'agendado'
      and a.inicio >= public.agora_local()
      and not public.turno_cobre_agendamento(p_turnos, a.inicio, a.fim)
  ) then
    raise exception 'O novo expediente deixaria reservas futuras de fora. Ajuste essas reservas antes de editar o turno.';
  end if;

  insert into public.expedientes_barbeiros (barbeiro_id, turnos)
  values (p_barbeiro_id, p_turnos)
  on conflict (barbeiro_id) do update set turnos = excluded.turnos;
end
$$;

revoke execute on function public.salvar_expediente_barbeiro(bigint, jsonb) from public, anon;
grant execute on function public.salvar_expediente_barbeiro(bigint, jsonb) to authenticated;

-- O banco valida tanto reservas novas quanto reagendamentos. O lock no
-- barbeiro serializa a reserva com uma edição simultânea do expediente.
create or replace function public.validar_expediente_agendamento() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  v_turnos jsonb;
begin
  perform 1 from public.barbeiros b where b.id = new.barbeiro_id for share;
  select e.turnos into v_turnos
  from public.expedientes_barbeiros e
  where e.barbeiro_id = new.barbeiro_id;
  if found and not public.turno_cobre_agendamento(v_turnos, new.inicio, new.fim) then
    raise exception 'Esse horário está fora do expediente do barbeiro. Escolha outro.';
  end if;
  return new;
end
$$;

revoke execute on function public.validar_expediente_agendamento() from public, anon, authenticated;

drop trigger if exists validar_expediente_agendamento on public.agendamentos;
create trigger validar_expediente_agendamento
  before insert or update of inicio, fim, barbeiro_id on public.agendamentos
  for each row when (new.status = 'agendado')
  execute function public.validar_expediente_agendamento();

commit;
