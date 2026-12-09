# Avisos para o barbeiro (notificação no app + WhatsApp)

Quando um cliente agenda, o barbeiro escolhido recebe:

- uma **notificação no app**: "Novo agendamento — Nome · 10/12/2026 às 14:30";
- uma **mensagem no WhatsApp** com o nome do cliente, a data e a hora.

## Como funciona

```
cliente agenda  ->  banco (gatilho)  ->  função avisar-barbeiro  ->  Firebase (push)
                                                               ->  WhatsApp Cloud API
```

Cada barbeiro já é uma conta de login ligada a uma barbearia (`barbeiros.usuario_id` e
`barbeiros.barbearia_id`). O aviso vai só para o barbeiro do agendamento. O WhatsApp dele fica na
tabela `barbeiros` e **não aparece para os clientes**.

Cada canal é opcional e independente: dá para começar só com a notificação no app e ligar o
WhatsApp depois. Se um falhar, o outro ainda é enviado, e o cliente agenda normalmente de qualquer jeito.

## 1. Banco de dados

1. No **SQL Editor** do Supabase, rode `supabase/avisos_barbeiro.sql` (depois do `schema.sql`).
2. No fim do arquivo há dois valores de exemplo. Troque e rode o `update`:

       update public.config_avisos set valor = 'https://SEU-PROJETO.supabase.co/functions/v1/avisar-barbeiro' where chave = 'url';
       update public.config_avisos set valor = 'uma-senha-longa-que-voce-inventou' where chave = 'segredo';

   `SEU-PROJETO` é a parte antes de `.supabase.co` na sua Project URL. Guarde a senha: ela vai
   também na função (passo 4).

## 2. Firebase (notificação no app)

1. Em https://console.firebase.google.com crie um projeto (o Analytics pode ficar desligado).
2. **Adicionar app → Android**, com o nome de pacote `com.example.barber_hub`
   (o `applicationId` do `android/app/build.gradle.kts`; se você trocar um dia, troque aqui também).
3. Baixe o `google-services.json`. **Não precisa colocá-lo no projeto**: só copie quatro valores
   dele para o arquivo `firebase_app.json` (copie o `firebase_app.example.json`):

   | firebase_app.json | no google-services.json |
   |---|---|
   | `FIREBASE_API_KEY` | `api_key` → `current_key` |
   | `FIREBASE_APP_ID` | `client_info` → `mobilesdk_app_id` |
   | `FIREBASE_SENDER_ID` | `project_info` → `project_number` |
   | `FIREBASE_PROJECT_ID` | `project_info` → `project_id` |

4. Em **Configurações do projeto → Contas de serviço**, clique em **Gerar nova chave privada**.
   O conteúdo desse `.json` vai no segredo `FIREBASE_SERVICE_ACCOUNT` (passo 4).
   **Nunca coloque esse arquivo no app nem no Git.**

## 3. WhatsApp (mensagem)

Usa a API oficial **WhatsApp Business Cloud API**, da Meta.

1. Em https://developers.facebook.com crie um app com o produto **WhatsApp**.
2. Anote o **Phone number ID** do número que vai enviar as mensagens e gere um **token permanente**
   (usuário do sistema no Business Manager). O token temporário do painel expira em 24 horas.
3. Em **WhatsApp Manager → Modelos de mensagem**, crie o modelo:
   - nome: `novo_agendamento`
   - categoria: **Utilidade**
   - idioma: **Português (BR)**
   - corpo, com **exatamente 3 variáveis nesta ordem**:

         Novo agendamento! Cliente: {{1}}. Data: {{2}}. Hora: {{3}}.

   - preencha exemplos para as variáveis (ex.: `João`, `10/12/2026`, `14:30`) e envie para aprovação.

Regras da Meta que valem lembrar:

- O barbeiro está **iniciando** a conversa com o seu número, então só mensagem modelo aprovada
  funciona (texto livre só vale dentro de 24 h depois de ele ter escrito para o número).
- Só envie para quem **aceitou receber**. No app, o próprio barbeiro cadastra o número dele, o que
  funciona como esse aceite. Deixe isso claro no seu termo de uso.
- Enquanto usa o **número de teste** da Meta, só é possível enviar para telefones que você adicionou
  como destinatários de teste no painel.

## 4. Função no Supabase

1. **Edge Functions → Deploy a new function** (pelo editor do painel), nome `avisar-barbeiro`.
   Cole o conteúdo de `supabase/functions/avisar-barbeiro/index.ts`.
   Pela linha de comando, a alternativa é: `supabase functions deploy avisar-barbeiro --no-verify-jwt`.
2. **Desligue "Verify JWT"** nessa função. O gatilho do banco não envia login de usuário; quem
   protege a função é a senha do passo 1 (`x-webhook-secret`).
3. Em **Edge Functions → Secrets**, cadastre:

   | Segredo | Valor |
   |---|---|
   | `WEBHOOK_SECRET` | a mesma senha do `config_avisos` |
   | `FIREBASE_SERVICE_ACCOUNT` | o conteúdo inteiro do `.json` da conta de serviço |
   | `WHATSAPP_TOKEN` | token permanente da Meta |
   | `WHATSAPP_PHONE_NUMBER_ID` | Phone number ID |
   | `WHATSAPP_TEMPLATE` | *(opcional)* nome do modelo, padrão `novo_agendamento` |
   | `WHATSAPP_LANG` | *(opcional)* padrão `pt_BR` |
   | `WHATSAPP_API_VERSION` | *(opcional)* padrão `v26.0` |

   `SUPABASE_URL` e `SUPABASE_SERVICE_ROLE_KEY` já existem sozinhos dentro das funções.

## 5. App

    flutter pub get
    flutter run --dart-define-from-file=supabase.json --dart-define-from-file=firebase_app.json

Sem o `firebase_app.json` o app funciona normalmente, só não registra o aparelho para notificação.
Use um emulador **com Google Play** ou um celular de verdade (o Firebase precisa do Google Play Services).

## 6. Testar

1. Entre no app como **barbeiro** e aceite a permissão de notificação. Abra o
   **sininho** e toque na **engrenagem** para cadastrar seu WhatsApp com DDD.
2. Em outro aparelho, ou depois de sair, entre como **cliente** e agende com esse barbeiro.
3. Se não chegou, veja o resultado em **Edge Functions → avisar-barbeiro → Logs**. Cada agendamento
   gera uma linha como `agendamento 12 {"push":"push enviado para 1 aparelho(s)","whatsapp":"whatsapp ignorado: ..."}`.
   O lado do banco aparece em:

       select id, status_code, content, created from net._http_response order by created desc limit 5;

   (`401` = senha diferente nos dois lugares; sem linhas = a url/segredo do `config_avisos` ainda
   estão com o valor de exemplo.)

## Avisos de cancelamento para o cliente

Execute `supabase/avisos_cliente.sql` no **SQL Editor**. A central do cliente
registra cancelamentos feitos pelo barbeiro a partir da instalação da migração.

Para habilitar também o push no Android, publique novamente a função
`avisar-barbeiro` com o código atualizado e a mesma configuração de segredos
descrita acima. Entre como cliente no Android, aceite as notificações e use
outra sessão para cancelar um horário futuro como barbeiro. O aviso aparece
no sininho e o resultado do push fica nos logs da Edge Function.

## Limites desta versão

- O push está disponível no **Android**. A central de notificações funciona
  dentro do app, inclusive na web e no desktop.
- O barbeiro só recebe o aviso se tiver conta de login ligada (`ligar_barbeiro.sql`).
- Se a mensagem de WhatsApp for recusada (modelo não aprovado, número inválido), o erro aparece
  nos logs da função; o push não é afetado.
