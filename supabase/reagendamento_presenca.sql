-- Rode após schema.sql em instalações novas e existentes.
begin;

alter table public.agendamentos
  drop constraint agendamentos_status_check,
  add constraint agendamentos_status_check
    check (status in ('agendado', 'cancelado', 'concluido', 'falta'));

-- Mantém a consulta de dois parâmetros usada no agendamento comum.
-- Ao reagendar, só o cliente pode desconsiderar o próprio horário.
create or replace function public.horarios_ocupados(
  p_barbeiro_id bigint,
  p_dia date,
  p_ignorar_agendamento_id bigint
) returns table (inicio timestamp, fim timestamp)
language sql stable security definer set search_path = ''
as $$
  select a.inicio, a.fim
  from public.agendamentos a
  where a.barbeiro_id = p_barbeiro_id
    and a.status = 'agendado'
    and a.inicio >= p_dia
    and a.inicio < p_dia + 1
    and not (
      a.id is not distinct from p_ignorar_agendamento_id
      and a.cliente_id is not distinct from auth.uid()
    )
$$;

create or replace function public.reagendar_agendamento(
  p_id bigint,
  p_inicio_anterior timestamp,
  p_novo_inicio timestamp
) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_agendamento public.agendamentos;
  v_barbearia public.barbearias;
  v_duracao interval;
  v_fim timestamp;
  v_minuto int;
  v_agora timestamp := public.agora_local();
begin
  select * into v_agendamento
  from public.agendamentos
  where id = p_id and cliente_id = auth.uid()
  for update;

  if not found or v_agendamento.status <> 'agendado' or v_agendamento.inicio <= v_agora then
    raise exception 'Não foi possível reagendar este horário.';
  end if;
  if v_agendamento.inicio = p_novo_inicio then
    return;
  end if;
  if v_agendamento.inicio is distinct from p_inicio_anterior then
    raise exception 'Este agendamento mudou. Consulte o horário atualizado.';
  end if;

  select * into v_barbearia from public.barbearias where id = v_agendamento.barbearia_id;
  v_duracao := v_agendamento.fim - v_agendamento.inicio;
  v_fim := p_novo_inicio + v_duracao;
  v_minuto := extract(hour from p_novo_inicio)::int * 60 + extract(minute from p_novo_inicio)::int;

  -- Usa as regras de expediente de agendar() e a duração da reserva original.
  if p_novo_inicio is null
     or p_novo_inicio <= v_agora
     or p_novo_inicio > v_agora + interval '60 days'
     or not (extract(isodow from p_novo_inicio)::int = any (v_barbearia.dias_abertos))
     or v_minuto < v_barbearia.abre_min
     or v_fim > date_trunc('day', p_novo_inicio) + make_interval(mins => v_barbearia.fecha_min)
     or (v_minuto - v_barbearia.abre_min) % 30 <> 0
     or extract(second from p_novo_inicio) <> 0
  then
    raise exception 'Horário fora do expediente ou já passado.';
  end if;

  -- O UPDATE preserva o ID, o serviço e o preço. A restrição sem_conflito
  -- garante que uma disputa pelo novo horário mantenha a reserva original.
  update public.agendamentos
     set inicio = p_novo_inicio, fim = v_fim
   where id = p_id;
exception
  when exclusion_violation or deadlock_detected then
    raise exception 'Esse horário não está mais disponível. Escolha outro.';
end
$$;

create or replace function public.registrar_presenca(p_id bigint, p_compareceu boolean)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_status text := case when p_compareceu then 'concluido' else 'falta' end;
  v_barbeiro_id bigint := public.meu_barbeiro_id();
begin
  if p_compareceu is null or v_barbeiro_id is null then
    raise exception 'Não foi possível registrar a presença.';
  end if;

  update public.agendamentos
     set status = v_status
   where id = p_id
     and barbeiro_id = v_barbeiro_id
     and status = 'agendado'
     and fim <= public.agora_local();

  if not found and not exists (
    select 1 from public.agendamentos
    where id = p_id and barbeiro_id = v_barbeiro_id and status = v_status
  ) then
    raise exception 'Não foi possível registrar a presença.';
  end if;
end
$$;

revoke execute on function
  public.horarios_ocupados(bigint, date, bigint),
  public.reagendar_agendamento(bigint, timestamp, timestamp),
  public.registrar_presenca(bigint, boolean)
  from public, anon;

grant execute on function
  public.horarios_ocupados(bigint, date, bigint),
  public.reagendar_agendamento(bigint, timestamp, timestamp),
  public.registrar_presenca(bigint, boolean)
  to authenticated;

commit;
