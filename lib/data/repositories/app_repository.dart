import 'package:flutter/foundation.dart';

import '../models/agendamento.dart';
import '../models/barbearia.dart';
import '../models/barbeiro.dart';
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
  });

  Future<Agendamento> agendar({
    required Barbearia barbearia,
    required Barbeiro barbeiro,
    required Servico servico,
    required DateTime data,
    required String hora,
  });

  Future<List<Agendamento>> meusAgendamentos();

  /// Cria a barbearia e transforma a conta logada no barbeiro dela.
  Future<void> cadastrarBarbearia({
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
  });

  /// Agendamentos do barbeiro logado em [dia], em ordem de horário.
  Future<List<Agendamento>> agendaDoBarbeiro(DateTime dia);

  /// Cancela um horário futuro (o próprio cliente ou o barbeiro).
  Future<void> cancelar(int agendamentoId);
}
