-- Liga a conta de login de um barbeiro à barbearia dele.
-- 1) O barbeiro cria a conta normalmente pelo app ("Cadastre-se").
-- 2) Troque o e-mail, o nome e a barbearia abaixo e rode no SQL Editor.
-- 3) Ele sai e entra de novo no app: vai abrir o painel do barbeiro.
-- 4) No painel, ele toca no sino e cadastra o WhatsApp para receber os avisos.
update public.barbeiros
   set usuario_id = (select id from auth.users where email = 'carlos@exemplo.com')
 where nome = 'Carlos' and barbearia_id = 1
returning id, nome, usuario_id;  -- usuario_id vazio = e-mail não encontrado

-- Opcional: cadastrar o WhatsApp por aqui em vez de pelo app
-- (55 + DDD + número, só dígitos).
-- update public.barbeiros set whatsapp = '5512999990001'
--  where nome = 'Carlos' and barbearia_id = 1;
