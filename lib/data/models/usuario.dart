class Usuario {
  final String id;
  final String nome;
  final String email;
  final String? telefone;

  /// Conta ligada a um barbeiro: abre o painel em vez da tela de cliente.
  final bool ehBarbeiro;
  final int? barbeariaRecepcaoId;

  const Usuario({
    required this.id,
    required this.nome,
    required this.email,
    this.telefone,
    this.ehBarbeiro = false,
    this.barbeariaRecepcaoId,
  });
}
