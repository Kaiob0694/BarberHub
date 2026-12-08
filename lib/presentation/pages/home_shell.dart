import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/repository_provider.dart';
import '../state/abas.dart';
import 'barbearias_page.dart';
import 'cadastrar_barbearia_page.dart';
import 'login_page.dart';
import 'meus_agendamentos_page.dart';

/// Tela principal depois do login: abas "Barbearias" e "Agendamentos".
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  void _sair(BuildContext context) {
    repository.sair();
    abaAtual.value = 0;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final nome = repository.usuarioAtual?.nome.split(' ').first ?? '';

    return ValueListenableBuilder<int>(
      valueListenable: abaAtual,
      builder: (context, aba, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              nomeApp,
              style: const TextStyle(
                color: AppColors.destaque,
                fontWeight: FontWeight.w800,
              ),
            ),
            actions: [
              if (nome.isNotEmpty)
                Center(
                  child: Text(
                    'Olá, $nome',
                    style: const TextStyle(color: AppColors.suave),
                  ),
                ),
              IconButton(
                tooltip: 'Cadastrar minha barbearia',
                icon: const Icon(Icons.add_business_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const CadastrarBarbeariaPage(),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Sair',
                icon: const Icon(Icons.logout),
                onPressed: () => _sair(context),
              ),
            ],
          ),
          body: IndexedStack(
            index: aba,
            children: const [
              BarbeariasPage(),
              MeusAgendamentosPage(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: aba,
            onDestinationSelected: (i) => abaAtual.value = i,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon: Icon(Icons.storefront),
                label: 'Barbearias',
              ),
              NavigationDestination(
                icon: Icon(Icons.event_outlined),
                selectedIcon: Icon(Icons.event),
                label: 'Agendamentos',
              ),
            ],
          ),
        );
      },
    );
  }
}
