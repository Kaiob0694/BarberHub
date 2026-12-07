import 'package:flutter/material.dart';

import '../../data/repositories/repository_provider.dart';
import 'home_shell.dart';
import 'login_page.dart';
import 'painel_barbeiro_page.dart';

/// Escolhe a tela conforme quem está logado.
Widget telaInicial() {
  final usuario = repository.usuarioAtual;
  if (usuario == null) return const LoginPage();
  return usuario.ehBarbeiro ? const PainelBarbeiroPage() : const HomeShell();
}
