import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/agendamento.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import 'agendar_page.dart';

class MeusAgendamentosPage extends StatefulWidget {
  const MeusAgendamentosPage({super.key});

  @override
  State<MeusAgendamentosPage> createState() => _MeusAgendamentosPageState();
}

class _MeusAgendamentosPageState extends State<MeusAgendamentosPage> {
  late Future<List<Agendamento>> _futuro = repository.meusAgendamentos();

  @override
  void initState() {
    super.initState();
    repository.addListener(_recarregar);
  }

  @override
  void dispose() {
    repository.removeListener(_recarregar);
    super.dispose();
  }

  void _recarregar() {
    if (!mounted) return;
    setState(() {
      _futuro = repository.meusAgendamentos();
    });
  }

  Future<void> _cancelar(Agendamento a) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar agendamento?'),
        content: Text(
          '${a.servico.nome} em ${a.barbearia.nome}, '
          '${formatarData(a.inicio)} às ${formatarHora(a.inicio)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cancelar agendamento'),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await repository.cancelar(a.id);
      messenger.showSnackBar(
          const SnackBar(content: Text('Agendamento cancelado.')));
    } on RepositoryException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.mensagem)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Agendamento>>(
      future: _futuro,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: _recarregar,
              child: const Text('Não foi possível carregar. Tentar de novo'),
            ),
          );
        }
        final todos = snapshot.data ?? [];
        final proximos = todos.where((a) => a.ehProximo).toList();
        final historico =
            todos.where((a) => !a.ehProximo).toList().reversed.toList();

        if (todos.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Você ainda não tem agendamentos.\nEscolha uma barbearia na aba "Barbearias".',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.suave, height: 1.5),
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Próximos',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            if (proximos.isEmpty)
              const Text(
                'Nenhum agendamento futuro.',
                style: TextStyle(color: AppColors.suave),
              )
            else
              for (final a in proximos)
                _ItemAgendamento(
                  agendamento: a,
                  aoCancelar: () => _cancelar(a),
                  aoReagendar: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => AgendarPage.reagendar(agendamento: a),
                    ),
                  ),
                ),
            if (historico.isNotEmpty) ...[
              const SizedBox(height: 22),
              const Text(
                'Histórico',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              for (final a in historico) _ItemAgendamento(agendamento: a),
            ],
          ],
        );
      },
    );
  }
}

class _ItemAgendamento extends StatelessWidget {
  const _ItemAgendamento({
    required this.agendamento,
    this.aoCancelar,
    this.aoReagendar,
  });

  final Agendamento agendamento;
  final VoidCallback? aoCancelar;
  final VoidCallback? aoReagendar;

  @override
  Widget build(BuildContext context) {
    final a = agendamento;
    final corStatus = switch (a.status) {
      StatusAgendamento.agendado => AppColors.suave,
      StatusAgendamento.concluido => AppColors.sucesso,
      StatusAgendamento.cancelado || StatusAgendamento.falta => AppColors.erro,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.superficie,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${a.servico.nome} · ${a.barbearia.nome}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            '${formatarData(a.inicio)} às ${formatarHora(a.inicio)} · com ${a.barbeiro.nome}',
            style: const TextStyle(color: AppColors.suave, fontSize: 13),
          ),
          const SizedBox(height: 2),
          Text(
            formatarPreco(a.preco),
            style: const TextStyle(
              color: AppColors.destaque,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          if (aoReagendar != null)
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: aoReagendar,
                  child: const Text('Reagendar'),
                ),
                TextButton(
                  onPressed: aoCancelar,
                  child: const Text('Cancelar'),
                ),
              ],
            )
          else
            Text(
              a.status.rotulo,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: corStatus,
              ),
            ),
        ],
      ),
    );
  }
}
