import 'barbearia.dart';
import 'barbeiro.dart';
import 'servico.dart';

enum StatusAgendamento { agendado, cancelado }

class Agendamento {
  final int id;
  final String usuarioId;
  final String clienteNome;
  final String? clienteTelefone;
  final Barbearia barbearia;
  final Barbeiro barbeiro;
  final Servico servico;
  final DateTime inicio;
  StatusAgendamento status;

  Agendamento({
    required this.id,
    required this.usuarioId,
    required this.clienteNome,
    this.clienteTelefone,
    required this.barbearia,
    required this.barbeiro,
    required this.servico,
    required this.inicio,
    this.status = StatusAgendamento.agendado,
  });

  DateTime get fim => inicio.add(Duration(minutes: servico.duracaoMin));

  double get preco => servico.preco;

  /// Ainda vai acontecer e não foi cancelado.
  bool get ehProximo =>
      status == StatusAgendamento.agendado && inicio.isAfter(DateTime.now());
}
