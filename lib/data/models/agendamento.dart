import 'barbearia.dart';
import 'barbeiro.dart';
import 'servico.dart';

enum StatusAgendamento {
  agendado,
  cancelado,
  concluido,
  falta;

  String get rotulo => switch (this) {
        agendado => 'Aguardando registro',
        cancelado => 'Cancelado',
        concluido => 'Concluído',
        falta => 'Falta',
      };
}

class Agendamento {
  final int id;
  final String? usuarioId;
  final int? clienteRecepcaoId;
  final String clienteNome;
  final String? clienteTelefone;
  final Barbearia barbearia;
  final Barbeiro barbeiro;
  final Servico servico;
  final DateTime inicio;
  final DateTime criadoEm;
  StatusAgendamento status;

  Agendamento({
    required this.id,
    required this.usuarioId,
    this.clienteRecepcaoId,
    required this.clienteNome,
    this.clienteTelefone,
    required this.barbearia,
    required this.barbeiro,
    required this.servico,
    required this.inicio,
    DateTime? criadoEm,
    this.status = StatusAgendamento.agendado,
  }) : criadoEm = criadoEm ?? DateTime.now();

  DateTime get fim => inicio.add(Duration(minutes: servico.duracaoMin));

  double get preco => servico.preco;

  bool get podeRegistrarPresenca =>
      status == StatusAgendamento.agendado && !fim.isAfter(DateTime.now());

  /// Ainda vai acontecer e está agendado.
  bool get ehProximo =>
      status == StatusAgendamento.agendado && inicio.isAfter(DateTime.now());
}
