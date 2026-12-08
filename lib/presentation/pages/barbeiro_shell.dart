import 'package:flutter/material.dart';

import '../state/abas.dart';
import 'painel_barbeiro_page.dart';
import 'perfil_barbeiro_page.dart';

/// Tela principal do barbeiro: navbar de baixo com "Agenda" e "Perfil".
class BarbeiroShell extends StatelessWidget {
  const BarbeiroShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: abaBarbeiro,
      builder: (context, aba, _) {
        return Scaffold(
          body: IndexedStack(
            index: aba,
            children: const [
              PainelBarbeiroPage(),
              PerfilBarbeiroPage(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: aba,
            onDestinationSelected: (i) => abaBarbeiro.value = i,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: 'Agenda',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Perfil',
              ),
            ],
          ),
        );
      },
    );
  }
}
