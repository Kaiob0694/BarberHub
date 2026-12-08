import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/avisos_push.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/whatsapp.dart';
import '../../data/models/agendamento.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import '../widgets/mensagem_erro.dart';
import 'login_page.dart';

/// Painel do barbeiro: a agenda de um dia, atualizada em tempo real.
class PainelBarbeiroPage extends StatefulWidget {
  const PainelBarbeiroPage({super.key});

  @override
  State<PainelBarbeiroPage> createState() => _PainelBarbeiroPageState();
}

class _PainelBarbeiroPageState extends State<PainelBarbeiroPage> {
  late DateTime _dia = _hoje();
  List<Agendamento>? _agenda;
  String? _erro;
  int _requisicao = 0;

  // Avisos de novo agendamento (notificação no app + WhatsApp).
  String? _whatsapp;
  bool _whatsappCarregado = false;
  StatusPush _statusPush = StatusPush.indisponivel;

  static DateTime _hoje() {
    final agora = DateTime.now();
    return DateTime(agora.year, agora.month, agora.day);
  }

  @override
  void initState() {
    super.initState();
    repository.addListener(_carregar);
    _carregar();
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

  String get _textoPush => switch (_statusPush) {
        StatusPush.ativo => 'Notificação no app: ativada neste aparelho.',
        StatusPush.permissaoNegada =>
          'Notificação no app: permissão negada. Ative nas configurações do Android.',
        StatusPush.erro => 'Notificação no app: não foi possível ativar agora.',
        StatusPush.indisponivel =>
          'Notificação no app: indisponível nesta versão do app.',
      };

  Future<void> _abrirAvisos() async {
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
    repository.removeListener(_carregar);
    super.dispose();
  }

  Future<void> _carregar() async {
    if (!mounted) return;
    final minhaRequisicao = ++_requisicao;
    try {
      final agenda = await repository.agendaDoBarbeiro(_dia);
      if (!mounted || minhaRequisicao != _requisicao) return;
      setState(() {
        _agenda = agenda;
        _erro = null;
      });
    } on RepositoryException catch (e) {
      if (!mounted || minhaRequisicao != _requisicao) return;
      setState(() {
        _agenda ??= [];
        _erro = e.mensagem;
      });
    }
  }

  void _irPara(DateTime dia) {
    setState(() {
      _dia = dia;
      _agenda = null;
      _erro = null;
    });
    _carregar();
  }

  Future<void> _sair() async {
    repository.removeListener(_carregar);
    // Ainda logado: o banco esquece este aparelho e para de mandar avisos para cá.
    await AvisosPush.parar();
    repository.sair();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  Future<void> _cancelar(Agendamento a) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar horário?'),
        content: Text(
          '${a.clienteNome}, ${a.servico.nome} às ${formatarHora(a.inicio)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cancelar horário'),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await repository.cancelar(a.id);
      messenger.showSnackBar(const SnackBar(content: Text('Horário cancelado.')));
    } on RepositoryException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.mensagem)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final agenda = _agenda;

    return Scaffold(
      appBar: AppBar(
        title: Text('Agenda · ${repository.usuarioAtual?.nome ?? ''}'),
        actions: [
          IconButton(
            tooltip: 'Avisos de novos agendamentos',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: _abrirAvisos,
          ),
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _carregar,
          ),
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: _sair,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              _seletorDeDia(),
              Expanded(
                child: agenda == null
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: _carregar,
                        child: _conteudo(agenda),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _seletorDeDia() {
    final ehHoje = _dia == _hoje();
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Dia anterior',
            icon: const Icon(Icons.chevron_left),
            onPressed: () =>
                _irPara(DateTime(_dia.year, _dia.month, _dia.day - 1)),
          ),
          Expanded(
            child: TextButton(
              onPressed: ehHoje ? null : () => _irPara(_hoje()),
              child: Text(
                '${ehHoje ? 'Hoje' : nomeDiaSemana(_dia.weekday)} · '
                '${formatarData(_dia)}',
                style: const TextStyle(
                  color: AppColors.texto,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Próximo dia',
            icon: const Icon(Icons.chevron_right),
            onPressed: () =>
                _irPara(DateTime(_dia.year, _dia.month, _dia.day + 1)),
          ),
        ],
      ),
    );
  }

  Widget _conteudo(List<Agendamento> agenda) {
    final ativos =
        agenda.where((a) => a.status == StatusAgendamento.agendado).toList();
    final total = ativos.fold<double>(0, (soma, a) => soma + a.preco);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (_erro != null) MensagemErro(_erro!),
        if (_whatsappCarregado && _whatsapp == null) _lembreteWhatsapp(),
        Row(
          children: [
            _resumo('Agendamentos', '${ativos.length}'),
            const SizedBox(width: 10),
            _resumo('Cancelados', '${agenda.length - ativos.length}'),
            const SizedBox(width: 10),
            _resumo('Previsto', formatarPreco(total)),
          ],
        ),
        const SizedBox(height: 16),
        if (agenda.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Text(
              'Nenhum agendamento neste dia.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.suave),
            ),
          )
        else
          for (final a in agenda) _item(a),
      ],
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
          TextButton(onPressed: _abrirAvisos, child: const Text('Cadastrar')),
        ],
      ),
    );
  }

  Widget _resumo(String titulo, String valor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.superficie,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borda),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.suave, fontSize: 12),
            ),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                valor,
                style: const TextStyle(
                  color: AppColors.destaque,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(Agendamento a) {
    final cancelado = a.status == StatusAgendamento.cancelado;
    final telefone = a.clienteTelefone;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.superficie,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borda),
      ),
      child: Row(
        children: [
          Column(
            children: [
              Text(
                formatarHora(a.inicio),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              Text(
                formatarHora(a.fim),
                style: const TextStyle(color: AppColors.suave, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.clienteNome,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${a.servico.nome} · ${formatarPreco(a.preco)}',
                  style: const TextStyle(color: AppColors.suave, fontSize: 13),
                ),
                if (telefone != null)
                  SelectableText(
                    telefone,
                    style: const TextStyle(color: AppColors.suave, fontSize: 13),
                  ),
              ],
            ),
          ),
          if (cancelado)
            const Text(
              'Cancelado',
              style: TextStyle(color: Color(0xFFF3A89D), fontSize: 12),
            )
          else if (a.ehProximo)
            IconButton(
              tooltip: 'Cancelar horário',
              icon: const Icon(Icons.close, color: AppColors.erro),
              onPressed: () => _cancelar(a),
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
      title: const Text('Avisos de novos agendamentos'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quando um cliente agendar com você, chega uma notificação no app '
              'e uma mensagem no WhatsApp com o nome do cliente, a data e a hora.',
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
