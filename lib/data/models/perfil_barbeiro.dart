import 'barbearia.dart';
import 'barbeiro.dart';

/// Dados da tela "Meu perfil": o barbeiro logado e a barbearia onde ele atende.
class PerfilBarbeiro {
  final Barbeiro barbeiro;
  final Barbearia barbearia;

  const PerfilBarbeiro({required this.barbeiro, required this.barbearia});
}
