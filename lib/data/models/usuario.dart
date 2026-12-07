class Usuario {
  final int id;
  final String nome;
  final String email;
  final String? telefone;

  const Usuario({
    required this.id,
    required this.nome,
    required this.email,
    this.telefone,
  });
}
