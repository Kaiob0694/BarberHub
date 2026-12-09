import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/avisos_push.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/whatsapp.dart';
import '../../data/models/barbeiro.dart';
import '../../data/models/perfil_barbeiro.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import '../state/abas.dart';
import '../widgets/cabecalho_barbeiro.dart';
import '../widgets/calendario_mes.dart';
import '../widgets/mensagem_erro.dart';
import 'dia_agenda_page.dart';
import 'notificacoes_barbeiro_page.dart';

/// Painel do barbeiro: calendário do mês com os dias que têm clientes marcados.
/// Tocar em um dia abre os agendamentos dele.
class PainelBarbeiroPage extends StatefulWidget {
  const PainelBarbeiroPage({super.key});

  @override
  State<PainelBarbeiroPage> createState() => _PainelBarbeiroPageState();
}

class _PainelBarbeiroPageState extends State<PainelBarbeiroPage> {
  late DateTime _mes = _mesAtual();

  /// Dia do mês -> quantos clientes marcados (cancelados não contam).
  Map<int, int>? _marcados;
  String? _erro;
  int _requisicao = 0;
  PerfilBarbeiro? _perfil;
  int _requisicaoPerfil = 0;

  // Avisos de novo agendamento (notificação no app + WhatsApp).
  String? _whatsapp;
  bool _whatsappCarregado = false;
  StatusPush _statusPush = StatusPush.indisponivel;
  bool _temAvisosNaoLidos = false;
  int _requisicaoAvisos = 0;

  static DateTime _mesAtual() {
    final agora = DateTime.now();
    return DateTime(agora.year, agora.month);
  }

  @override
  void initState() {
    super.initState();
    repository.addListener(_atualizarPainel);
    abaBarbeiro.addListener(_aoMudarAba);
    _atualizarPagina();
    _prepararAvisos();
  }

  /// Carrega o WhatsApp salvo e liga a notificação neste aparelho.
  Future<void> _prepararAvisos() async {
    try {
      final numero = await repository.meuWhatsapp();
      if (!mounted) return;
      setState(() {
        _whatsapp = numero;
        _whatsappCarregado = true;
      });
    } on RepositoryException {
      // sem o dado, só não mostramos o lembrete de cadastrar o WhatsApp
    }
    final status = await AvisosPush.iniciar();
    if (!mounted) return;
    setState(() => _statusPush = status);
  }

  void _aoMudarAba() {
    if (abaBarbeiro.value == 0) _carregarPerfil();
  }

  Future<void> _carregarPerfil() async {
    final requisicao = ++_requisicaoPerfil;
    try {
      final perfil = await repository.meuPerfilBarbeiro();
      if (!mounted || requisicao != _requisicaoPerfil) return;
      setState(() => _perfil = perfil);
    } on RepositoryException {
      // O nome da sessão continua disponível quando a consulta falha.
    }
  }

  Future<void> _atualizarPagina() async {
    await Future.wait([_carregarPerfil(), _atualizarPainel()]);
  }

  Future<void> _atualizarPainel() async {
    await Future.wait([_carregar(), _atualizarSininho()]);
  }

  Future<void> _atualizarSininho() async {
    final requisicao = ++_requisicaoAvisos;
    try {
      final temNaoLidos = await repository.temAvisosNaoLidos();
      if (!mounted || requisicao != _requisicaoAvisos) return;
      setState(() => _temAvisosNaoLidos = temNaoLidos);
    } on RepositoryException {
      // A central mostra o erro e permite tentar novamente.
    }
  }

  Future<void> _abrirNotificacoes() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => NotificacoesBarbeiroPage(
          abrirConfiguracoes: _abrirConfiguracoesAvisos,
        ),
      ),
    );
    if (mounted) _atualizarSininho();
  }

  String get _textoPush => switch (_statusPush) {
        StatusPush.ativo => 'Push no Android: ativo neste aparelho.',
        StatusPush.permissaoNegada =>
          'Push no Android: permissão negada. Ative nas configurações do Android.',
        StatusPush.erro => 'Push no Android: não foi possível ativar agora.',
        StatusPush.indisponivel =>
          'Push no Android: indisponível nesta versão do app.',
      };

  Future<void> _abrirConfiguracoesAvisos() async {
    final numero = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoAvisos(
        whatsappAtual: formatarWhatsapp(_whatsapp),
        textoPush: _textoPush,
      ),
    );
    if (numero == null || !mounted) return; // tocou em Cancelar

    final messenger = ScaffoldMessenger.of(context);
    try {
      final salvo = await repository.definirMeuWhatsapp(numero);
      if (!mounted) return;
      setState(() {
        _whatsapp = salvo;
        _whatsappCarregado = true;
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            salvo == null ? 'WhatsApp removido.' : 'WhatsApp de avisos salvo.',
          ),
        ),
      );
    } on RepositoryException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.mensagem)));
    }
  }

  @override
  void dispose() {
    repository.removeListener(_atualizarPainel);
    abaBarbeiro.removeListener(_aoMudarAba);
    super.dispose();
  }

  Future<void> _carregar() async {
    if (!mounted) return;
    final minhaRequisicao = ++_requisicao;
    try {
      final marcados = await repository.diasAgendados(_mes);
      if (!mounted || minhaRequisicao != _requisicao) return;
      setState(() {
        _marcados = marcados;
        _erro = null;
      });
    } on RepositoryException catch (e) {
      if (!mounted || minhaRequisicao != _requisicao) return;
      setState(() {
        _marcados ??= {};
        _erro = e.mensagem;
      });
    }
  }

  void _irParaMes(DateTime mes) {
    setState(() {
      _mes = mes;
      _marcados = null;
      _erro = null;
    });
    _carregar();
  }

  void _abrirDia(DateTime dia) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DiaAgendaPage(dia: dia)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final marcados = _marcados;
    final total = marcados?.values.fold<int>(0, (soma, n) => soma + n);
    final usuario = repository.usuarioAtual;
    final barbeiro = _perfil?.barbeiro ??
        (usuario == null ? null : Barbeiro(id: 0, nome: usuario.nome));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda'),
        actions: [
          IconButton(
            tooltip: _temAvisosNaoLidos
                ? 'Notificações não lidas'
                : 'Notificações',
            icon: Badge(
              backgroundColor: AppColors.destaque,
              isLabelVisible: _temAvisosNaoLidos,
              child: const Icon(Icons.notifications_outlined),
            ),
            onPressed: _abrirNotificacoes,
          ),
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _atualizarPagina,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: RefreshIndicator(
            onRefresh: _atualizarPagina,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (barbeiro != null) ...[
                  CabecalhoBarbeiro(
                    barbeiro: barbeiro,
                    barbearia: _perfil?.barbearia.nome,
                  ),
                  const SizedBox(height: 16),
                ],
                if (_erro != null) MensagemErro(_erro!),
                if (_whatsappCarregado && _whatsapp == null)
                  _lembreteWhatsapp(),
                CalendarioMes(
                  mes: _mes,
                  marcados: marcados ?? const {},
                  aoMudarMes: _irParaMes,
                  aoTocarDia: _abrirDia,
                ),
                const SizedBox(height: 16),
                if (total == null)
                  const Center(child: CircularProgressIndicator())
                else if (_erro == null)
                  Text(
                    switch (total) {
                      0 => 'Nenhum agendamento neste mês.',
                      1 => '1 agendamento neste mês.',
                      _ => '$total agendamentos neste mês.',
                    },
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.suave),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _lembreteWhatsapp() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.superficie,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.destaque),
      ),
      child: Row(
        children: [
          const Icon(Icons.chat_outlined, color: AppColors.destaque),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Cadastre seu WhatsApp para receber uma mensagem a cada novo agendamento.',
              style: TextStyle(fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: _abrirConfiguracoesAvisos,
            child: const Text('Cadastrar'),
          ),
        ],
      ),
    );
  }
}

/// Janela onde o barbeiro cadastra o WhatsApp que recebe os avisos.
/// Devolve o número normalizado ("" apaga) ou null se cancelar.
class _DialogoAvisos extends StatefulWidget {
  const _DialogoAvisos({required this.whatsappAtual, required this.textoPush});

  final String whatsappAtual;
  final String textoPush;

  @override
  State<_DialogoAvisos> createState() => _DialogoAvisosState();
}

class _DialogoAvisosState extends State<_DialogoAvisos> {
  late final TextEditingController _campo =
      TextEditingController(text: widget.whatsappAtual);
  String? _erro;

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  void _salvar() {
    final numero = normalizarWhatsapp(_campo.text);
    if (numero == null) {
      setState(() => _erro = 'Informe o DDD e o número. Ex.: (12) 99999-0001');
      return;
    }
    Navigator.of(context).pop(numero);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Configurar avisos'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Receba avisos de novos agendamentos por push no Android e, '
              'se cadastrar seu número, por WhatsApp.',
              style: TextStyle(color: AppColors.suave, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _campo,
              keyboardType: TextInputType.phone,
              autofocus: widget.whatsappAtual.isEmpty,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9 ()+\-]')),
              ],
              decoration: InputDecoration(
                labelText: 'Seu WhatsApp (com DDD)',
                hintText: '(12) 99999-0001',
                errorText: _erro,
              ),
              onChanged: (_) {
                if (_erro != null) setState(() => _erro = null);
              },
              onSubmitted: (_) => _salvar(),
            ),
            const SizedBox(height: 4),
            const Text(
              'Deixe vazio para parar de receber no WhatsApp.',
              style: TextStyle(color: AppColors.suave, fontSize: 12),
            ),
            const SizedBox(height: 14),
            Text(
              widget.textoPush,
              style: const TextStyle(color: AppColors.suave, fontSize: 12),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _salvar, child: const Text('Salvar')),
      ],
    );
  }
}
