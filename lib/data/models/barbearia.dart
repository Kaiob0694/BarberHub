import 'dart:typed_data';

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

  /// Endereços (URLs) das fotos guardadas na nuvem. A primeira é a capa.
  final List<String> fotos;

  /// Fotos em memória (só no modo demonstração, onde não há nuvem).
  final List<Uint8List> fotosLocais;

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
    this.fotos = const [],
    this.fotosLocais = const [],
  });

  int get totalFotos => fotos.length + fotosLocais.length;

  /// Mesma barbearia com outra lista de barbeiros (usado no modo demonstração
  /// para refletir a foto de perfil que o barbeiro acabou de escolher).
  Barbearia comBarbeiros(List<Barbeiro> novos) => Barbearia(
        id: id,
        nome: nome,
        descricao: descricao,
        endereco: endereco,
        cidade: cidade,
        telefone: telefone,
        abreMin: abreMin,
        fechaMin: fechaMin,
        diasAbertos: diasAbertos,
        servicos: servicos,
        barbeiros: novos,
        fotos: fotos,
        fotosLocais: fotosLocais,
      );

  double? get precoMinimo {
    if (servicos.isEmpty) return null;
    return servicos.map((s) => s.preco).reduce((a, b) => a < b ? a : b);
  }
}
