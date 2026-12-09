import 'package:flutter/foundation.dart';

import '../models/agendamento.dart';
import '../models/aviso_agendamento.dart';
import '../models/barbearia.dart';
import '../models/cliente_recepcao.dart';
import '../models/expediente.dart';
import '../models/barbeiro.dart';
import '../models/foto_upload.dart';
import '../models/perfil_barbeiro.dart';
import '../models/servico.dart';
import '../models/usuario.dart';

/// Erro com mensagem pronta para mostrar ao usuário.
class RepositoryException implements Exception {
  final String mensagem;
  const RepositoryException(this.mensagem);

  @override
  String toString() => mensagem;
}

/// Contrato de dados do app. Há duas implementações: na nuvem
/// (SupabaseAppRepository) e em memória (MockAppRepository, modo demonstração).
abstract class AppRepository extends ChangeNotifier {
  Usuario? get usuarioAtual;

  Future<Usuario> entrar(String email, String senha);

  Future<Usuario> cadastrar({
    required String nome,
    required String email,
    String? telefone,
    required String senha,
  });

  void sair();

  Future<List<Barbearia>> listarBarbearias({String busca = ''});

  /// Horários livres ("HH:MM") do barbeiro em [data].
  Future<List<String>> horariosDisponiveis({
    required Barbearia barbearia,
    required Barbeiro barbeiro,
    required Servico servico,
    required DateTime data,
    int? ignorarAgendamentoId,
  });

  Future<Agendamento> agendar({
    required Barbearia barbearia,
    required Barbeiro barbeiro,
    required Servico servico,
    required DateTime data,
    required String hora,
  });

  /// Troca apenas a data e a hora de uma reserva futura do cliente.
  Future<void> reagendar(
    Agendamento agendamento, {
    required DateTime data,
    required String hora,
  });

  Future<List<Agendamento>> meusAgendamentos();

  /// Cria a barbearia e transforma a conta logada no barbeiro dela.
  /// Devolve quantas [fotos] foram salvas (a barbearia é criada mesmo que
  /// alguma foto falhe, então confira o número devolvido).
  Future<int> cadastrarBarbearia({
    required String nome,
    required String endereco,
    required String cidade,
    required String telefone,
    required int abreMin,
    required int fechaMin,
    required Set<int> dias,
    required String servico,
    required int duracaoMin,
    required double preco,
    List<FotoUpload> fotos = const [],
  });

  /// Agendamentos do barbeiro logado em [dia], em ordem de horário.
  Future<List<Agendamento>> agendaDoBarbeiro(DateTime dia);

  /// Quantos agendamentos sem cancelamento o barbeiro tem em cada dia de
  /// [mes] (a chave é o dia do mês; dias sem ninguém ficam de fora).
  Future<Map<int, int>> diasAgendados(DateTime mes);

  /// Cancela um horário futuro (o próprio cliente ou o barbeiro).
  Future<void> cancelar(int agendamentoId);

  /// O barbeiro registra o resultado após o fim do horário.
  Future<void> registrarPresenca(
    int agendamentoId, {
    required bool compareceu,
  });

  // ---------- Recepção ----------
  Future<Barbearia> barbeariaDaRecepcao();

  Future<List<Agendamento>> agendaDaRecepcao(DateTime dia);

  Future<Map<int, Expediente>> expedientesDosBarbeiros(Iterable<int> ids);

  Future<ClienteRecepcao> cadastrarClienteRecepcao(String nome, String telefone);

  Future<ClienteRecepcao?> buscarClienteRecepcao(String telefone);

  Future<void> salvarAgendamentoRecepcao({
    required int barbeiroId,
    required int servicoId,
    required DateTime data,
    required String hora,
    String? clienteEmail,
    int? clienteRecepcaoId,
    Agendamento? original,
  });

  /// Turnos nulos restauram o expediente da barbearia.
  Future<void> salvarExpedienteBarbeiro(int barbeiroId, Expediente? turnos);

  // ---------- Perfil do barbeiro ----------
  /// Barbeiro logado e a barbearia dele (null se a conta não for de barbeiro).
  Future<PerfilBarbeiro?> meuPerfilBarbeiro();

  /// Define a foto de perfil do barbeiro logado. Só existe UMA foto por
  /// barbeiro: a nova substitui a anterior.
  Future<void> definirMinhaFoto(FotoUpload foto);

  /// Apaga a foto de perfil do barbeiro logado.
  Future<void> removerMinhaFoto();

  // ---------- Avisos ----------
  Future<List<AvisoAgendamento>> listarAvisos({
    int? antesDe,
    int limite = 30,
    bool doCliente = false,
  });

  Future<bool> temAvisosNaoLidos({bool doCliente = false});

  Future<void> marcarAvisoLido(
    int id, {
    bool incluirAnteriores = false,
    bool doCliente = false,
  });

  /// Guarda o aparelho para receber a notificação de novo agendamento.
  Future<void> registrarDispositivo(String token, String plataforma);

  /// Esquece o aparelho (ao sair da conta).
  Future<void> removerDispositivo(String token);

  /// WhatsApp do barbeiro logado (só dígitos, com 55), ou null se não cadastrou.
  Future<String?> meuWhatsapp();

  /// Salva o WhatsApp onde o barbeiro recebe os avisos. Texto vazio apaga.
  /// Devolve o número já normalizado (null se foi apagado).
  Future<String?> definirMeuWhatsapp(String numero);
}
