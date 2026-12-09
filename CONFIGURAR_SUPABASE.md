# Ligar o BarberHub ao banco na nuvem

1. Crie uma conta e um projeto em https://supabase.com (há plano gratuito).
2. No painel do projeto, abra **SQL Editor**, cole todo o `supabase/schema.sql` e clique em **Run**.
3. Para testar sem confirmar e-mail: **Authentication**, provedor **Email**, desligue **Confirm email**.
   Ligue de novo antes de publicar o app.
4. Clique em **Connect** e copie a **Project URL** e a **publishable key**.
5. Copie `supabase.example.json` para `supabase.json` e cole os dois valores.
   Use só a chave *publishable*, nunca a *secret*.
6. Rode:

       flutter pub get
       flutter run --dart-define-from-file=supabase.json

   Para gerar o APK: `flutter build apk --dart-define-from-file=supabase.json`

## Cadastro de barbearia e fotos
Na tela de login há o botão **Cadastrar minha barbearia**: ele cria a conta do dono,
a barbearia e envia as fotos de uma vez. Para isso funcionar na nuvem:

1. No **SQL Editor**, rode também `supabase/cadastrar_barbearia.sql` e depois
   `supabase/fotos_barbearia.sql` (cria a coluna de fotos e o bucket `barbearias`).
2. Em **Authentication**, deixe **Confirm email** desligado enquanto testa. Com ele ligado
   o app não consegue entrar logo após criar a conta, e o cadastro da barbearia não termina.
3. Rode `flutter pub get` (novo pacote `image_picker`).

## Liberar o painel para um barbeiro
O barbeiro cria a conta no app; depois rode `supabase/ligar_barbeiro.sql` com o e-mail dele.
Ele sai e entra de novo.

## Reagendamento e registro de presença
Execute `supabase/reagendamento_presenca.sql` no **SQL Editor** após instalar o
`schema.sql`. Em um projeto que já tem agendamentos, execute apenas esse
arquivo para atualizar a agenda e preservar as reservas existentes.

## Avisos de novos agendamentos para o barbeiro
Execute `supabase/central_notificacoes.sql` no **SQL Editor** após o `schema.sql`
para habilitar o histórico do sininho. Ele mostra também os agendamentos
existentes e guarda a leitura por reserva. Para configurar o push no Android e
o WhatsApp, siga `CONFIGURAR_AVISOS.md`.

## Avisos de cancelamento para o cliente
Execute `supabase/avisos_cliente.sql` no **SQL Editor** após o `schema.sql` para
habilitar o sininho do cliente. Os avisos aparecem na central quando o
barbeiro cancela um horário. Se o projeto usa Firebase, publique a versão
atualizada da Edge Function `avisar-barbeiro` para entregar também o push no
Android, conforme `CONFIGURAR_AVISOS.md`.

## Painel da recepção

1. Execute `supabase/painel_recepcao.sql` no **SQL Editor** após o `schema.sql`.
2. Cadastre a conta da atendente pelo app. No **SQL Editor**, use o e-mail
   cadastrado e troque `1` pelo ID da unidade na tabela `barbearias`:

       insert into public.recepcionistas (usuario_id, barbearia_id)
       select id, 1
       from auth.users
       where lower(email) = lower('atendente@exemplo.com')
       on conflict (usuario_id) do update
         set barbearia_id = excluded.barbearia_id
       returning usuario_id, barbearia_id;

3. Saia e entre de novo na conta para abrir a **Recepção**. Ela pode ver a
   agenda da unidade e cadastrar os turnos semanais de seus profissionais.
   O expediente individual vale para novas reservas e reagendamentos.

Para habilitar **Marcar horário** e **Reagendar** na recepção, execute
`supabase/agendamentos_recepcao.sql` após `painel_recepcao.sql` e
`reagendamento_presenca.sql`. Para clientes com conta no BarberHub, use o
e-mail cadastrado. Ao reagendar, a reserva continua vinculada ao mesmo
cliente. Se trocar o serviço, a reserva passa a usar o preço e a
duração do novo serviço.

### Cadastro rápido de clientes na recepção

Execute `supabase/clientes_recepcao.sql` após as migrações do painel e
de agendamentos da recepção. Atualize o app da recepção e dos barbeiros antes
de criar a primeira reserva presencial, pois versões anteriores esperam
uma conta de login em todas as reservas.

Em **Marcar horário**, use **Cadastrar cliente** para salvar nome e telefone
com DDD. Depois selecione barbeiro, serviço e horário. Em uma visita futura,
**Buscar por telefone** recupera o cadastro da mesma unidade. Esse cadastro
é da barbearia e pode ser usado mesmo que o cliente ainda não tenha login
no app.

## Modo demonstração
`flutter run` sem o `supabase.json` usa dados em memória.
Barbeiro de teste: `barbeiro@barbearia.com` / `12345678`.
Recepção de teste: `recepcao@barbearia.com` / `12345678`.
No modo demonstração nada é salvo.

## Trocar os dados de exemplo
Edite as barbearias, serviços e barbeiros em **Table Editor**.


## Comando no terminal
(rodar pelo banco de dados )
$ flutter pub get
flutter run -d chrome --dart-define-from-file=supabase.json (chrome)
flutter run --dart-define-from-file=supabase.json (USB)