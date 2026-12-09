import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/agendamento.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import '../widgets/mensagem_erro.dart';

/// Agendamentos do barbeiro em um dia, atualizados em tempo real.
/// Abre quando ele toca em um dia do calendário.
class DiaAgendaPage extends StatefulWidget {
  const DiaAgendaPage({super.key, required this.dia});

  final DateTime dia;

  @override
  State<DiaAgendaPage> createState() => _DiaAgendaPageState();
}

class _DiaAgendaPageState extends State<DiaAgendaPage> {
  late DateTime _dia = widget.dia;
  List<Agendamento>? _agenda;
  String? _erro;
  int _requisicao = 0;
  late final Timer _atualizarAcoes;
  final Set<int> _registrandoPresenca = {};

  static DateTime _hoje() {
    final agora = DateTime.now();
    return DateTime(agora.year, agora.month, agora.day);
  }

  @override
  void initState() {
    super.initState();
    repository.addListener(_carregar);
    _carregar();
    _atualizarAcoes = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_agenda?.any((a) => a.status == StatusAgendamento.agendado) ??
          false) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _atualizarAcoes.cancel();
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
      messenger
          .showSnackBar(const SnackBar(content: Text('Horário cancelado.')));
    } on RepositoryException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.mensagem)));
    }
  }

  Future<void> _registrarPresenca(
    Agendamento a, {
    required bool compareceu,
  }) async {
    final acao = compareceu ? 'Concluir atendimento' : 'Marcar falta';
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$acao?'),
        content: Text(
          '${a.clienteNome}, ${a.servico.nome} às ${formatarHora(a.inicio)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(acao),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;

    setState(() => _registrandoPresenca.add(a.id));
    final messenger = ScaffoldMessenger.of(context);
    try {
      await repository.registrarPresenca(a.id, compareceu: compareceu);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            compareceu ? 'Atendimento concluído.' : 'Falta registrada.',
          ),
        ),
      );
    } on RepositoryException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.mensagem)));
      _carregar();
    } finally {
      if (mounted) setState(() => _registrandoPresenca.remove(a.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final agenda = _agenda;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agendamentos do dia'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _carregar,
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
    final cancelados =
        agenda.where((a) => a.status == StatusAgendamento.cancelado).length;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (_erro != null) MensagemErro(_erro!),
        Row(
          children: [
            _resumo('Pendentes', '${ativos.length}'),
            const SizedBox(width: 10),
            _resumo('Cancelados', '$cancelados'),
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
    final registrando = _registrandoPresenca.contains(a.id);
    final telefone = a.clienteTelefone;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.superficie,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                children: [
                  Text(
                    formatarHora(a.inicio),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    formatarHora(a.fim),
                    style:
                        const TextStyle(color: AppColors.suave, fontSize: 12),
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
                      style:
                          const TextStyle(color: AppColors.suave, fontSize: 13),
                    ),
                    if (telefone != null)
                      SelectableText(
                        telefone,
                        style: const TextStyle(
                            color: AppColors.suave, fontSize: 13),
                      ),
                    if (!a.ehProximo)
                      Text(
                        a.status.rotulo,
                        style: TextStyle(
                          fontSize: 12,
                          color: switch (a.status) {
                            StatusAgendamento.agendado => AppColors.suave,
                            StatusAgendamento.concluido => AppColors.sucesso,
                            StatusAgendamento.cancelado ||
                            StatusAgendamento.falta =>
                              AppColors.erro,
                          },
                        ),
                      ),
                  ],
                ),
              ),
              if (a.ehProximo)
                IconButton(
                  tooltip: 'Cancelar horário',
                  icon: const Icon(Icons.close, color: AppColors.erro),
                  onPressed: () => _cancelar(a),
                ),
            ],
          ),
          if (a.podeRegistrarPresenca || registrando) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton(
                  onPressed: registrando
                      ? null
                      : () => _registrarPresenca(a, compareceu: true),
                  child: const Text('Concluir atendimento'),
                ),
                TextButton(
                  onPressed: registrando
                      ? null
                      : () => _registrarPresenca(a, compareceu: false),
                  child: const Text('Marcar falta'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
