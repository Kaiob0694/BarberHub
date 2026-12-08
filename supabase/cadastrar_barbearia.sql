-- Permite cadastrar uma barbearia pelo app. Rode UMA vez no SQL Editor,
-- depois do schema.sql. Quem cadastra vira o barbeiro dela.
create or replace function public.cadastrar_barbearia(
  p_nome text, p_endereco text, p_cidade text, p_telefone text,
  p_abre_min int, p_fecha_min int, p_dias int[],
  p_servico text, p_duracao_min int, p_preco numeric
) returns bigint
language plpgsql security definer set search_path = ''
as $$
declare
  v_barbearia bigint;
  v_barbeiro  bigint;
  v_nome      text;
begin
  if auth.uid() is null then
    raise exception 'Faça login para cadastrar.';
  end if;
  if public.meu_barbeiro_id() is not null then
    raise exception 'Esta conta já é de um barbeiro.';
  end if;
  if coalesce(trim(p_nome), '') = '' or coalesce(trim(p_servico), '') = ''
     or coalesce(cardinality(p_dias), 0) = 0
     or not (p_dias <@ array[1,2,3,4,5,6,7])
  then
    raise exception 'Preencha o nome, o serviço e os dias de atendimento.';
  end if;

  insert into public.barbearias
    (nome, endereco, cidade, telefone, abre_min, fecha_min, dias_abertos)
  values
    (trim(p_nome), trim(p_endereco), trim(p_cidade), trim(p_telefone),
     p_abre_min, p_fecha_min, p_dias)
  returning id into v_barbearia;

  insert into public.servicos (barbearia_id, nome, duracao_min, preco)
  values (v_barbearia, trim(p_servico), p_duracao_min, p_preco);

  select coalesce(nullif(trim(raw_user_meta_data ->> 'nome'), ''), email)
    into v_nome from auth.users where id = auth.uid();

  insert into public.barbeiros (barbearia_id, nome, usuario_id)
  values (v_barbearia, v_nome, auth.uid())
  returning id into v_barbeiro;

  return v_barbeiro;
end
$$;

revoke execute on function public.cadastrar_barbearia(text, text, text, text, int, int, int[], text, int, numeric)
  from public, anon;
grant execute on function public.cadastrar_barbearia(text, text, text, text, int, int, int[], text, int, numeric)
  to authenticated;
