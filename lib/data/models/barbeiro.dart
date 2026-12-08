import 'dart:typed_data';

class Barbeiro {
  final int id;
  final String nome;

  /// Endereço (URL) da foto de perfil guardada na nuvem. Só existe 1 por barbeiro.
  final String? fotoUrl;

  /// Foto de perfil em memória (só no modo demonstração, onde não há nuvem).
  final Uint8List? fotoLocal;

  const Barbeiro({
    required this.id,
    required this.nome,
    this.fotoUrl,
    this.fotoLocal,
  });

  bool get temFoto =>
      fotoLocal != null || (fotoUrl != null && fotoUrl!.isNotEmpty);
}
