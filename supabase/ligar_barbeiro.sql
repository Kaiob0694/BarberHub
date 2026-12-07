-- 1) O barbeiro cria a conta normalmente pelo app ("Cadastre-se").
-- 2) Troque o e-mail e o nome abaixo e rode no SQL Editor.
-- 3) Ele sai e entra de novo no app: vai abrir o painel do barbeiro.
update public.barbeiros
   set usuario_id = (select id from auth.users where email = 'carlos@exemplo.com')
 where nome = 'Carlos' and barbearia_id = 1
returning id, nome, usuario_id;  -- usuario_id vazio = e-mail não encontrado
