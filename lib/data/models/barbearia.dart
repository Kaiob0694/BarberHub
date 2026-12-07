import 'barbeiro.dart';
import 'servico.dart';

class Barbearia {
  final int id;
  final String nome;
  final String descricao;
  final String endereco;
  final String cidade;
  final String telefone;

  /// Expediente em minutos desde 00:00 (ex.: 9h = 540).
  final int abreMin;
  final int fechaMin;

  /// Dias em que abre, no padrão do Dart: 1 = segunda ... 7 = domingo.
  final Set<int> diasAbertos;

  final List<Servico> servicos;
  final List<Barbeiro> barbeiros;

  const Barbearia({
    required this.id,
    required this.nome,
    required this.descricao,
    required this.endereco,
    required this.cidade,
    required this.telefone,
    required this.abreMin,
    required this.fechaMin,
    required this.diasAbertos,
    required this.servicos,
    required this.barbeiros,
  });

  double? get precoMinimo {
    if (servicos.isEmpty) return null;
    return servicos.map((s) => s.preco).reduce((a, b) => a < b ? a : b);
  }
}
