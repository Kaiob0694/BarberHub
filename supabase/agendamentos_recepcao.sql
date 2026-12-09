-- Execute após reagendamento_presenca.sql e painel_recepcao.sql.
begin;

-- A recepção também pode desconsiderar a própria reserva ao procurar
-- um novo horário na mesma unidade, inclusive horários sobrepostos a ela.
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
      and (
        a.cliente_id is not distinct from (select auth.uid())
        or a.barbearia_id is not distinct from (select public.minha_barbearia_recepcao())
      )
    )
$$;

create or replace function public.salvar_agendamento_recepcao(
  p_barbeiro_id bigint,
  p_servico_id bigint,
  p_inicio timestamp,
  p_cliente_email text default null,
  p_agendamento_id bigint default null,
  p_inicio_anterior timestamp default null,
  p_barbeiro_anterior_id bigint default null,
  p_servico_anterior_id bigint default null
) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_unidade_id bigint := public.minha_barbearia_recepcao();
  v_barbearia public.barbearias;
  v_servico public.servicos;
  v_agendamento public.agendamentos;
  v_cliente_id uuid;
  v_cliente_nome text;
  v_cliente_telefone text;
  v_servico_nome text;
  v_preco numeric(10, 2);
  v_duracao interval;
  v_fim timestamp;
  v_minuto int;
  v_agora timestamp := public.agora_local();
begin
  if v_unidade_id is null then
    raise exception 'Sua conta não tem acesso à recepção.';
  end if;

  select s.* into v_servico
  from public.servicos s
  where s.id = p_servico_id and s.barbearia_id = v_unidade_id;
  if not found or not exists (
    select 1 from public.barbeiros b
    where b.id = p_barbeiro_id and b.barbearia_id = v_unidade_id
  ) then
    raise exception 'Escolha um barbeiro e um serviço da sua unidade.';
  end if;

  v_servico_nome := v_servico.nome;
  v_preco := v_servico.preco;
  v_duracao := make_interval(mins => v_servico.duracao_min);

  if p_agendamento_id is null then
    select u.id, coalesce(nullif(trim(u.raw_user_meta_data ->> 'nome'), ''), u.email),
           nullif(trim(u.raw_user_meta_data ->> 'telefone'), '')
    into v_cliente_id, v_cliente_nome, v_cliente_telefone
    from auth.users u
    where lower(u.email) = lower(trim(p_cliente_email));
    if not found then
      raise exception 'Nenhum cliente cadastrado com esse e-mail.';
    end if;
  else
    select a.* into v_agendamento
    from public.agendamentos a
    where a.id = p_agendamento_id and a.barbearia_id = v_unidade_id
    for update;

    if not found or v_agendamento.status <> 'agendado' or v_agendamento.inicio <= v_agora then
      raise exception 'Não foi possível reagendar este horário.';
    end if;
    if v_agendamento.inicio = p_inicio and v_agendamento.barbeiro_id = p_barbeiro_id
       and v_agendamento.servico_id = p_servico_id then
      return;
    end if;
    if v_agendamento.inicio is distinct from p_inicio_anterior
       or v_agendamento.barbeiro_id is distinct from p_barbeiro_anterior_id
       or v_agendamento.servico_id is distinct from p_servico_anterior_id then
      raise exception 'Este agendamento mudou. Consulte a agenda atualizada.';
    end if;

    if v_agendamento.servico_id = p_servico_id then
      v_servico_nome := v_agendamento.servico_nome;
      v_preco := v_agendamento.preco;
      v_duracao := v_agendamento.fim - v_agendamento.inicio;
    end if;
  end if;

  select * into v_barbearia from public.barbearias where id = v_unidade_id;
  if p_inicio is null or p_inicio <= v_agora or p_inicio > v_agora + interval '60 days' then
    raise exception 'Escolha um horário futuro nos próximos 60 dias.';
  end if;

  v_fim := p_inicio + v_duracao;
  v_minuto := extract(hour from p_inicio)::int * 60 + extract(minute from p_inicio)::int;
  if not (extract(isodow from p_inicio)::int = any (v_barbearia.dias_abertos))
     or v_minuto < v_barbearia.abre_min
     or v_fim > date_trunc('day', p_inicio) + make_interval(mins => v_barbearia.fecha_min)
     or (v_minuto - v_barbearia.abre_min) % 30 <> 0
     or extract(second from p_inicio) <> 0 then
    raise exception 'Horário fora do expediente da barbearia.';
  end if;

  -- A restrição de sobreposição e o gatilho do expediente do barbeiro
  -- também valem para a recepção. Uma falha desfaz toda a alteração.
  if p_agendamento_id is null then
    insert into public.agendamentos (
      cliente_id, cliente_nome, cliente_telefone, barbearia_id, barbeiro_id,
      servico_id, servico_nome, preco, inicio, fim
    ) values (
      v_cliente_id, v_cliente_nome, v_cliente_telefone, v_unidade_id, p_barbeiro_id,
      p_servico_id, v_servico_nome, v_preco, p_inicio, v_fim
    );
  else
    update public.agendamentos
       set barbeiro_id = p_barbeiro_id, servico_id = p_servico_id,
           servico_nome = v_servico_nome, preco = v_preco,
           inicio = p_inicio, fim = v_fim
     where id = p_agendamento_id;
  end if;
exception
  when exclusion_violation or deadlock_detected then
    raise exception 'Esse horário não está mais disponível. Escolha outro.';
end
$$;

revoke execute on function public.salvar_agendamento_recepcao(
  bigint, bigint, timestamp, text, bigint, timestamp, bigint, bigint
) from public, anon;

grant execute on function public.salvar_agendamento_recepcao(
  bigint, bigint, timestamp, text, bigint, timestamp, bigint, bigint
) to authenticated;

-- O cliente mantém o mesmo fluxo, mas uma tela antiga não pode aceitar uma
-- troca simultânea de profissional ou serviço feita pela recepção.
create or replace function public.reagendar_agendamento(
  p_id bigint,
  p_inicio_anterior timestamp,
  p_novo_inicio timestamp,
  p_barbeiro_anterior_id bigint,
  p_servico_anterior_id bigint
) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_atual public.agendamentos;
begin
  select a.* into v_atual
  from public.agendamentos a
  where a.id = p_id and a.cliente_id = auth.uid()
  for update;

  if not found then
    raise exception 'Não foi possível reagendar este horário.';
  end if;
  if v_atual.barbeiro_id is distinct from p_barbeiro_anterior_id
     or v_atual.servico_id is distinct from p_servico_anterior_id then
    raise exception 'Este agendamento mudou. Consulte o horário atualizado.';
  end if;

  perform public.reagendar_agendamento(p_id, p_inicio_anterior, p_novo_inicio);
end
$$;

revoke execute on function public.reagendar_agendamento(
  bigint, timestamp, timestamp, bigint, bigint
) from public, anon;

grant execute on function public.reagendar_agendamento(
  bigint, timestamp, timestamp, bigint, bigint
) to authenticated;

commit;
