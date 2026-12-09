import 'package:flutter/material.dart';

import '../../core/avisos_push.dart';
import '../../core/constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import '../state/abas.dart';
import '../widgets/sininho_notificacoes.dart';
import 'barbearias_page.dart';
import 'cadastrar_barbearia_page.dart';
import 'login_page.dart';
import 'meus_agendamentos_page.dart';
import 'notificacoes_page.dart';

/// Tela principal depois do login: abas "Barbearias" e "Agendamentos".
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  bool _temAvisosNaoLidos = false;
  bool _saindo = false;
  int _requisicaoAvisos = 0;

  @override
  void initState() {
    super.initState();
    repository.addListener(_atualizarSininho);
    _atualizarSininho();
    AvisosPush.iniciar();
  }

  @override
  void dispose() {
    repository.removeListener(_atualizarSininho);
    super.dispose();
  }

  Future<void> _atualizarSininho() async {
    final requisicao = ++_requisicaoAvisos;
    try {
      final temNaoLidos = await repository.temAvisosNaoLidos(doCliente: true);
      if (!mounted || requisicao != _requisicaoAvisos) return;
      setState(() => _temAvisosNaoLidos = temNaoLidos);
    } on RepositoryException {
      // A central exibe a falha e permite recarregar os avisos.
    }
  }

  Future<void> _abrirNotificacoes() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => NotificacoesPage.cliente(
          abrirAgendamentos: () => abaAtual.value = 1,
        ),
      ),
    );
    if (mounted) _atualizarSininho();
  }

  Future<void> _sair() async {
    if (_saindo) return;
    setState(() => _saindo = true);
    await AvisosPush.parar();
    repository.sair();
    abaAtual.value = 0;
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  AppBar _cabecalho() {
    final nome =
        repository.usuarioAtual?.nome.trim().split(RegExp(r'\s+')).first ?? '';
    return AppBar(
      automaticallyImplyLeading: false,
      centerTitle: true,
      titleSpacing: 0,
      toolbarHeight: 64,
      title: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.superficie2,
                foregroundColor: AppColors.destaque,
                child: Text(
                    nome.isEmpty ? '?' : nome.characters.first.toUpperCase()),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      nomeApp,
                      style: TextStyle(
                        color: AppColors.destaque,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      nome.isEmpty ? 'Minha conta' : 'Olá, $nome',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              SininhoNotificacoes(
                temNaoLidas: _temAvisosNaoLidos,
                aoAbrir: _abrirNotificacoes,
              ),
              IconButton(
                tooltip: 'Cadastrar minha barbearia',
                icon: const Icon(Icons.add_business_outlined),
                onPressed: _saindo
                    ? null
                    : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CadastrarBarbeariaPage(),
                          ),
                        ),
              ),
              IconButton(
                tooltip: 'Sair',
                icon: const Icon(Icons.logout),
                onPressed: _saindo ? null : _sair,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: abaAtual,
      builder: (context, aba, _) {
        return Scaffold(
          appBar: _cabecalho(),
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
