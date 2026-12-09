import 'package:flutter/material.dart';

import '../../data/repositories/repository_provider.dart';
import 'barbeiro_shell.dart';
import 'home_shell.dart';
import 'login_page.dart';
import 'recepcao_page.dart';

/// Escolhe a tela conforme quem está logado.
Widget telaInicial() {
  final usuario = repository.usuarioAtual;
  if (usuario == null) return const LoginPage();
  if (usuario.barbeariaRecepcaoId != null) return const RecepcaoPage();
  return usuario.ehBarbeiro ? const BarbeiroShell() : const HomeShell();
}
