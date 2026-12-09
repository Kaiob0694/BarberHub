import 'agendamento.dart';

class AvisoAgendamento {
  const AvisoAgendamento({
    required this.id,
    required this.clienteNome,
    required this.servicoNome,
    required this.inicio,
    required this.criadoEm,
    required this.status,
    required this.lido,
  });

  final int id;
  final String clienteNome;
  final String servicoNome;
  final DateTime inicio;
  final DateTime criadoEm;
  final StatusAgendamento status;
  final bool lido;
}
