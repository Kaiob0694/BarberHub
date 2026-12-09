// BarberHub: avisa o barbeiro quando um cliente agenda e o cliente quando o barbeiro cancela.
//   - notificação no app (Firebase Cloud Messaging, API HTTP v1)
//   - mensagem de WhatsApp (WhatsApp Business Cloud API, mensagem modelo)
// Chamado pelos gatilhos em supabase/avisos_barbeiro.sql e supabase/avisos_cliente.sql.
// Segredos necessários: veja CONFIGURAR_AVISOS.md.

import { createClient } from "npm:@supabase/supabase-js@2";
import { importPKCS8, SignJWT } from "npm:jose@5";

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
);

type Agendamento = {
  id: number;
  cliente_nome: string;
  servico_nome: string;
  inicio: string; // "2026-12-10T14:30:00" (horário local da barbearia, sem fuso)
  status: string;
  barbearia_id: number;
  barbeiro_id: number;
};

type Barbeiro = {
  id: number;
  nome: string;
  whatsapp: string | null;
  usuario_id: string | null;
};

// ---------- Texto do aviso ----------
/** Mensagem modelo do WhatsApp não aceita quebra de linha nem espaços repetidos. */
function limpar(texto: string): string {
  return texto.replace(/\s+/g, " ").trim();
}

function formatarData(inicio: string): string {
  const [ano, mes, dia] = inicio.slice(0, 10).split("-");
  return `${dia}/${mes}/${ano}`;
}

function formatarHora(inicio: string): string {
  return inicio.slice(11, 16);
}

// ---------- Notificação no app (FCM) ----------
type ContaGoogle = { project_id: string; client_email: string; private_key: string };

async function tokenGoogle(conta: ContaGoogle): Promise<string> {
  const chave = await importPKCS8(conta.private_key, "RS256");
  const assinatura = await new SignJWT({
    scope: "https://www.googleapis.com/auth/firebase.messaging",
  })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(conta.client_email)
    .setSubject(conta.client_email)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt()
    .setExpirationTime("1h")
    .sign(chave);

  const resposta = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: assinatura,
    }),
  });
  const dados = await resposta.json();
  if (!resposta.ok || !dados.access_token) {
    throw new Error(`Google recusou o acesso: ${JSON.stringify(dados)}`);
  }
  return dados.access_token as string;
}

async function enviarPush(
  usuarioId: string | null,
  agendamentoId: number,
  notification: { title: string; body: string },
): Promise<string> {
  const bruto = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
  if (!bruto) return "push ignorado: FIREBASE_SERVICE_ACCOUNT não configurado";
  if (!usuarioId) return "push ignorado: destinatário sem conta de login";

  const { data: aparelhos, error } = await supabase
    .from("dispositivos")
    .select("token")
    .eq("usuario_id", usuarioId);
  if (error) throw new Error(`Erro ao buscar aparelhos: ${error.message}`);
  if (!aparelhos || aparelhos.length === 0) {
    return "push ignorado: nenhum aparelho registrado";
  }

  const conta = JSON.parse(bruto) as ContaGoogle;
  const acesso = await tokenGoogle(conta);
  const url = `https://fcm.googleapis.com/v1/projects/${conta.project_id}/messages:send`;

  let enviados = 0;
  const falhas: string[] = [];
  for (const { token } of aparelhos) {
    const resposta = await fetch(url, {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${acesso}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        message: {
          token,
          notification,
          data: { agendamento_id: String(agendamentoId) },
          android: { priority: "HIGH" },
        },
      }),
    });

    if (resposta.ok) {
      enviados++;
      continue;
    }
    const corpo = await resposta.text();
    // Aparelho que desinstalou o app: tira da lista para não tentar de novo.
    if (resposta.status === 404 || corpo.includes("UNREGISTERED")) {
      await supabase.from("dispositivos").delete().eq("token", token);
    }
    falhas.push(`${resposta.status} ${corpo.slice(0, 200)}`);
  }

  if (enviados === 0) throw new Error(`push falhou: ${falhas.join(" | ")}`);
  return `push enviado para ${enviados} aparelho(s)`;
}

// ---------- WhatsApp ----------
async function enviarWhatsapp(ag: Agendamento, barbeiro: Barbeiro): Promise<string> {
  const token = Deno.env.get("WHATSAPP_TOKEN");
  const numeroId = Deno.env.get("WHATSAPP_PHONE_NUMBER_ID");
  if (!token || !numeroId) return "whatsapp ignorado: WHATSAPP_TOKEN/WHATSAPP_PHONE_NUMBER_ID não configurados";
  if (!barbeiro.whatsapp) return "whatsapp ignorado: barbeiro sem WhatsApp cadastrado";

  const versao = Deno.env.get("WHATSAPP_API_VERSION") ?? "v26.0";
  const modelo = Deno.env.get("WHATSAPP_TEMPLATE") ?? "novo_agendamento";
  const idioma = Deno.env.get("WHATSAPP_LANG") ?? "pt_BR";

  // O modelo aprovado tem 3 variáveis, nesta ordem: {{1}} nome, {{2}} data, {{3}} hora.
  const resposta = await fetch(`https://graph.facebook.com/${versao}/${numeroId}/messages`, {
    method: "POST",
    headers: {
      "Authorization": `Bearer ${token}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      messaging_product: "whatsapp",
      recipient_type: "individual",
      to: barbeiro.whatsapp,
      type: "template",
      template: {
        name: modelo,
        language: { code: idioma },
        components: [{
          type: "body",
          parameters: [
            { type: "text", text: limpar(ag.cliente_nome) },
            { type: "text", text: formatarData(ag.inicio) },
            { type: "text", text: formatarHora(ag.inicio) },
          ],
        }],
      },
    }),
  });

  if (!resposta.ok) {
    throw new Error(`whatsapp falhou: ${resposta.status} ${(await resposta.text()).slice(0, 300)}`);
  }
  return "whatsapp enviado";
}

// ---------- Entrada ----------
Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("Método não permitido", { status: 405 });

  const segredo = Deno.env.get("WEBHOOK_SECRET");
  if (!segredo || req.headers.get("x-webhook-secret") !== segredo) {
    return new Response("Não autorizado", { status: 401 });
  }

  let agendamentoId: number;
  let evento: unknown;
  try {
    const dados = await req.json();
    agendamentoId = Number(dados.agendamento_id);
    evento = dados.evento;
  } catch {
    return new Response("Corpo inválido", { status: 400 });
  }
  if (!Number.isSafeInteger(agendamentoId) || agendamentoId <= 0) return new Response("agendamento_id inválido", { status: 400 });
  if (evento !== undefined && evento !== "cancelamento_barbeiro") {
    return new Response("Evento inválido", { status: 400 });
  }

  const { data: ag } = await supabase
    .from("agendamentos")
    .select("id, cliente_nome, servico_nome, inicio, status, barbearia_id, barbeiro_id")
    .eq("id", agendamentoId)
    .maybeSingle<Agendamento>();
  if (!ag) return Response.json({ ok: false, motivo: "agendamento não encontrado" }, { status: 404 });
  const cancelamento = evento === "cancelamento_barbeiro";
  if (ag.status !== (cancelamento ? "cancelado" : "agendado")) {
    return Response.json({ ok: true, motivo: "status incompatível com o aviso" });
  }

  if (cancelamento) {
    // A central só cria esse registro quando quem cancelou foi o barbeiro.
    const { data: aviso, error } = await supabase
      .from("avisos_cliente")
      .select("cliente_id")
      .eq("agendamento_id", ag.id)
      .maybeSingle();
    if (error) {
      console.error(`falha ao buscar aviso do agendamento ${ag.id}`, error.message);
      return Response.json({ ok: false, motivo: "falha ao consultar aviso" }, { status: 500 });
    }
    if (!aviso) return Response.json({ ok: true, motivo: "cancelamento sem aviso ao cliente" });

    try {
      const push = await enviarPush(aviso.cliente_id, ag.id, {
        title: "Agendamento cancelado",
        body: "O barbeiro cancelou um horário. Abra o BarberHub para ver os detalhes.",
      });
      console.log(`cancelamento ${ag.id}`, JSON.stringify({ push }));
      return Response.json({ ok: true, push });
    } catch (error) {
      console.error(`cancelamento ${ag.id}`, error);
      return Response.json({ ok: false, motivo: "falha no push do cancelamento" }, { status: 502 });
    }
  }

  const { data: barbeiro } = await supabase
    .from("barbeiros")
    .select("id, nome, whatsapp, usuario_id")
    .eq("id", ag.barbeiro_id)
    .maybeSingle<Barbeiro>();
  if (!barbeiro) return Response.json({ ok: false, motivo: "barbeiro não encontrado" }, { status: 404 });

  // Os dois canais são independentes: se um falhar, o outro ainda é enviado.
  const [push, whatsapp] = await Promise.allSettled([
    enviarPush(barbeiro.usuario_id, ag.id, {
      title: "Novo agendamento",
      body: `${limpar(ag.cliente_nome)} · ${formatarData(ag.inicio)} às ${formatarHora(ag.inicio)}`,
    }),
    enviarWhatsapp(ag, barbeiro),
  ]);

  const resumo = (r: PromiseSettledResult<string>) =>
    r.status === "fulfilled" ? r.value : `ERRO: ${(r.reason as Error).message}`;
  const resultado = { push: resumo(push), whatsapp: resumo(whatsapp) };
  console.log(`agendamento ${ag.id}`, JSON.stringify(resultado));

  return Response.json({ ok: true, ...resultado });
});
