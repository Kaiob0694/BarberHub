import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/agendamento.dart';
import '../../data/models/barbearia.dart';
import '../../data/models/barbeiro.dart';
import '../../data/models/expediente.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import '../widgets/avatar_barbeiro.dart';
import '../widgets/editar_expediente_dialog.dart';
import '../widgets/mensagem_erro.dart';
import 'agendar_page.dart';
import 'login_page.dart';

class RecepcaoPage extends StatefulWidget {
  const RecepcaoPage({super.key});

  @override
  State<RecepcaoPage> createState() => _RecepcaoPageState();
}

class _RecepcaoPageState extends State<RecepcaoPage> {
  DateTime _dia = DateUtils.dateOnly(DateTime.now());
  Barbearia? _unidade;
  Map<int, Expediente> _expedientes = {};
  List<Agendamento>? _agenda;
  int? _barbeiroId;
  String? _erro;
  int _requisicao = 0;

  @override
  void initState() {
    super.initState();
    repository.addListener(_carregar);
    _carregar();
  }

  @override
  void dispose() {
    repository.removeListener(_carregar);
    super.dispose();
  }

  Future<void> _carregar() async {
    final requisicao = ++_requisicao;
    final dia = _dia;
    try {
      final unidade = await repository.barbeariaDaRecepcao();
      final expedientes = await repository.expedientesDosBarbeiros(
        unidade.barbeiros.map((b) => b.id),
      );
      final agenda = await repository.agendaDaRecepcao(dia);
      if (!mounted || requisicao != _requisicao) return;
      setState(() {
        _unidade = unidade;
        _expedientes = expedientes;
        _agenda = agenda;
        if (!unidade.barbeiros.any((b) => b.id == _barbeiroId)) {
          _barbeiroId = null;
        }
        _erro = null;
      });
    } on RepositoryException catch (e) {
      if (!mounted || requisicao != _requisicao) return;
      setState(() => _erro = e.mensagem);
    }
  }

  void _mudarDia(DateTime dia) {
    if (_dia == dia) return;
    setState(() {
      _dia = dia;
      _agenda = null;
      _erro = null;
    });
    _carregar();
  }

  Future<void> _escolherDia() async {
    final escolhido = await showDatePicker(
      context: context,
      initialDate: _dia,
      firstDate: DateTime(_dia.year - 2),
      lastDate: DateTime(_dia.year + 3),
      helpText: 'Escolher data da agenda',
      cancelText: 'Voltar',
      confirmText: 'Selecionar',
    );
    if (mounted && escolhido != null) _mudarDia(escolhido);
  }

  Future<void> _editar(Barbearia unidade, Barbeiro barbeiro) async {
    final salvo = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EditarExpedienteDialog(
        unidade: unidade,
        barbeiro: barbeiro,
        expediente: _expedientes[barbeiro.id],
      ),
    );
    if (salvo != true || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Expediente de ${barbeiro.nome} atualizado.')),
    );
  }

  Future<void> _abrirAgendamento(Barbearia unidade,
      {Agendamento? original}) async {
    final barbeiroInicial =
        unidade.barbeiros.where((b) => b.id == _barbeiroId).firstOrNull;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final dia = await Navigator.of(context).push<DateTime>(
      MaterialPageRoute(
        builder: (_) => AgendarPage.recepcao(
          barbearia: unidade,
          dataInicial: _dia,
          agendamentoOriginal: original,
          barbeiroInicial: barbeiroInicial,
        ),
      ),
    );
    if (!mounted || dia == null) return;
    setState(() => _barbeiroId = null);
    if (dia != _dia) _mudarDia(dia);
  }

  void _sair() {
    repository.sair();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final unidade = _unidade;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recepção'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: _carregar,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Sair',
            onPressed: _sair,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: RefreshIndicator(
            onRefresh: _carregar,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (_erro != null) ...[
                  MensagemErro(_erro!),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: _carregar,
                      child: const Text('Tentar de novo'),
                    ),
                  ),
                ],
                if (unidade != null) ...[
                  _titulo(unidade),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 44)),
                      onPressed:
                          unidade.servicos.isEmpty || unidade.barbeiros.isEmpty
                              ? null
                              : () => _abrirAgendamento(unidade),
                      icon:
                          const Icon(Icons.event_available_outlined, size: 19),
                      label: const Text('Marcar horário'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _filtros(unidade),
                  const SizedBox(height: 16),
                  if (_agenda != null) _painel(unidade, _agenda!),
                ],
                if (_agenda == null && _erro == null)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _titulo(Barbearia unidade) {
    return Row(
      children: [
        const CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.superficie2,
          foregroundColor: AppColors.destaque,
          child: Icon(Icons.storefront_outlined),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                unidade.nome,
                style: const TextStyle(color: AppColors.suave),
              ),
              const Text(
                'Agenda da equipe',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _filtros(Barbearia unidade) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Dia anterior',
              onPressed: () =>
                  _mudarDia(DateTime(_dia.year, _dia.month, _dia.day - 1)),
              icon: const Icon(Icons.chevron_left),
            ),
            Flexible(
              child: OutlinedButton.icon(
                onPressed: _escolherDia,
                icon: const Icon(Icons.calendar_today_outlined, size: 17),
                label: Text(
                  DateUtils.isSameDay(_dia, DateTime.now())
                      ? 'Hoje · ${formatarDiaMes(_dia)}'
                      : '${nomeDiaSemana(_dia.weekday)} · ${formatarData(_dia)}',
                ),
              ),
            ),
            IconButton(
              tooltip: 'Próximo dia',
              onPressed: () =>
                  _mudarDia(DateTime(_dia.year, _dia.month, _dia.day + 1)),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        SizedBox(
          width: 230,
          child: DropdownButton<int>(
            isExpanded: true,
            value: _barbeiroId ?? 0,
            onChanged: (id) =>
                setState(() => _barbeiroId = id == 0 ? null : id),
            items: [
              const DropdownMenuItem(
                value: 0,
                child: Text('Todos os barbeiros'),
              ),
              for (final barbeiro in unidade.barbeiros)
                DropdownMenuItem(
                  value: barbeiro.id,
                  child: Text(barbeiro.nome, overflow: TextOverflow.ellipsis),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _painel(Barbearia unidade, List<Agendamento> agenda) {
    final barbeiros = unidade.barbeiros.where(
      (b) => _barbeiroId == null || b.id == _barbeiroId,
    );
    final porBarbeiro = <int, List<Agendamento>>{};
    for (final reserva in agenda) {
      (porBarbeiro[reserva.barbeiro.id] ??= []).add(reserva);
    }

    if (barbeiros.isEmpty) return const Text('Nenhum barbeiro nesta unidade.');

    return LayoutBuilder(
      builder: (context, caixa) {
        final largura =
            caixa.maxWidth >= 760 ? (caixa.maxWidth - 16) / 2 : caixa.maxWidth;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            for (final barbeiro in barbeiros)
              SizedBox(
                width: largura,
                child: _cartao(
                  unidade,
                  barbeiro,
                  porBarbeiro[barbeiro.id] ?? [],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _cartao(
    Barbearia unidade,
    Barbeiro barbeiro,
    List<Agendamento> agenda,
  ) {
    final expediente = _expedientes[barbeiro.id] ?? expedientePadrao(unidade);
    final turno = expediente[_dia.weekday];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.superficie,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarBarbeiro(barbeiro: barbeiro),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      barbeiro.nome,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      turno == null
                          ? 'Sem expediente neste dia'
                          : '${formatarMinutos(turno.abreMin)} a ${formatarMinutos(turno.fechaMin)}',
                      style: const TextStyle(color: AppColors.suave),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Editar expediente de ${barbeiro.nome}',
                icon: const Icon(
                  Icons.edit_calendar_outlined,
                  color: AppColors.destaque,
                ),
                onPressed: () => _editar(unidade, barbeiro),
              ),
            ],
          ),
          const Divider(height: 24),
          if (agenda.isEmpty)
            const Text(
              'Nenhum agendamento neste dia.',
              style: TextStyle(color: AppColors.suave),
            )
          else
            for (final reserva in agenda)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${formatarHora(reserva.inicio)}\n${formatarHora(reserva.fim)}',
                      style: const TextStyle(
                        color: AppColors.destaque,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(reserva.clienteNome),
                          Text(
                            reserva.status == StatusAgendamento.agendado
                                ? reserva.servico.nome
                                : '${reserva.servico.nome} · ${reserva.status.rotulo}',
                            style: const TextStyle(
                              color: AppColors.suave,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (reserva.ehProximo)
                      IconButton(
                        tooltip: 'Reagendar ${reserva.clienteNome}',
                        onPressed: () =>
                            _abrirAgendamento(unidade, original: reserva),
                        icon: const Icon(Icons.event_repeat_outlined, size: 20),
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
