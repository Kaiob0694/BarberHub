-- BarberHub: descobrir por que o agendamento não aparece para o barbeiro.
-- Rode cada bloco separadamente no SQL Editor do Supabase.

-- ============================================================
-- BLOCO 1: os barbeiros estão ligados a uma conta de login?
-- Se usuario_id estiver VAZIO, esse barbeiro nunca vê o painel dele.
-- ============================================================
select b.id            as barbeiro_id,
       b.nome          as barbeiro,
       b.barbearia_id,
       b.usuario_id,
       u.email         as email_da_conta
from public.barbeiros b
left join auth.users u on u.id = b.usuario_id
order by b.id;

-- ============================================================
-- BLOCO 2: últimos agendamentos e para QUAL barbeiro foram.
-- O barbeiro só vê os agendamentos que têm o id dele em barbeiro_id.
-- ============================================================
select a.id,
       a.cliente_nome,
       a.barbeiro_id,
       b.nome as barbeiro,
       a.inicio,
       a.status
from public.agendamentos a
join public.barbeiros b on b.id = a.barbeiro_id
order by a.criado_em desc
limit 10;

-- ============================================================
-- BLOCO 3: contas cadastradas (para conferir o e-mail do barbeiro).
-- ============================================================
select id, email, created_at
from auth.users
order by created_at desc
limit 20;

-- ============================================================
-- BLOCO 4: ligar o barbeiro à conta dele.
-- Troque os DOIS valores abaixo (e-mail da conta e nome do barbeiro
-- exatamente como aparece no BLOCO 1) e rode.
-- Se a coluna usuario_id voltar vazia, o e-mail não foi encontrado.
-- Depois: o barbeiro SAI e ENTRA de novo no app.
-- ============================================================
update public.barbeiros
   set usuario_id = (select id from auth.users where email = 'EMAIL_DO_BARBEIRO@exemplo.com')
 where nome = 'NOME_DO_BARBEIRO'
returning id, nome, barbearia_id, usuario_id;
