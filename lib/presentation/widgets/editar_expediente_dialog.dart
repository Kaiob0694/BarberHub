import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/barbearia.dart';
import '../../data/models/barbeiro.dart';
import '../../data/models/expediente.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import 'mensagem_erro.dart';

class EditarExpedienteDialog extends StatefulWidget {
  const EditarExpedienteDialog({
    super.key,
    required this.unidade,
    required this.barbeiro,
    required this.expediente,
  });

  final Barbearia unidade;
  final Barbeiro barbeiro;
  final Expediente? expediente;

  @override
  State<EditarExpedienteDialog> createState() => _EditarExpedienteDialogState();
}

class _EditarExpedienteDialogState extends State<EditarExpedienteDialog> {
  static const _dias = [
    'Segunda',
    'Terça',
    'Quarta',
    'Quinta',
    'Sexta',
    'Sábado',
    'Domingo',
  ];

  late final _padrao = expedientePadrao(widget.unidade);
  late Expediente _turnos = {...(widget.expediente ?? _padrao)};
  late bool _usarPadrao = widget.expediente == null;
  bool _salvando = false;
  String? _erro;

  void _alterarDia(int dia, bool aberto) {
    setState(() {
      _usarPadrao = false;
      _erro = null;
      if (aberto) {
        _turnos[dia] = _padrao[dia]!;
      } else {
        _turnos.remove(dia);
      }
    });
  }

  Future<void> _editarHorario(int dia, {required bool abertura}) async {
    final turno = _turnos[dia]!;
    final minuto = abertura ? turno.abreMin : turno.fechaMin;
    final selecionado = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minuto ~/ 60 % 24, minute: minuto % 60),
      helpText: abertura ? 'Início do turno' : 'Fim do turno',
      cancelText: 'Voltar',
      confirmText: 'Selecionar',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (!mounted || selecionado == null) return;
    final escolhido = selecionado.hour * 60 + selecionado.minute;
    final novo = abertura
        ? (abreMin: escolhido, fechaMin: turno.fechaMin)
        : (abreMin: turno.abreMin, fechaMin: escolhido == 0 ? 1440 : escolhido);
    setState(() {
      _turnos[dia] = novo;
      _usarPadrao = false;
      _erro = null;
    });
  }

  Future<void> _salvar() async {
    if (_salvando) return;
    for (final turno in _turnos.values) {
      if (turno.abreMin >= turno.fechaMin ||
          turno.abreMin < widget.unidade.abreMin ||
          turno.fechaMin > widget.unidade.fechaMin) {
        setState(
          () => _erro =
              'Os turnos devem ficar dentro do expediente da barbearia.',
        );
        return;
      }
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await repository.salvarExpedienteBarbeiro(
        widget.barbeiro.id,
        _usarPadrao ? null : _turnos,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on RepositoryException catch (e) {
      if (mounted)
        setState(() {
          _salvando = false;
          _erro = e.mensagem;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final unidade = widget.unidade;
    return PopScope(
      canPop: !_salvando,
      child: AlertDialog(
        title: Text('Expediente de ${widget.barbeiro.nome}'),
        scrollable: true,
        content: SizedBox(
          width: 440,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Horário da barbearia · ${formatarMinutos(unidade.abreMin)} a ${formatarMinutos(unidade.fechaMin)}',
                style: const TextStyle(color: AppColors.suave),
              ),
              if (_erro != null) ...[
                const SizedBox(height: 12),
                MensagemErro(_erro!),
              ],
              for (var dia = 1; dia <= 7; dia++) _linha(dia),
              TextButton(
                onPressed: _salvando || _usarPadrao
                    ? null
                    : () => setState(() {
                        _turnos = {..._padrao};
                        _usarPadrao = true;
                        _erro = null;
                      }),
                child: const Text('Usar horário da barbearia'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _salvando ? null : () => Navigator.of(context).pop(),
            child: const Text('Voltar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
            onPressed: _salvando ? null : _salvar,
            child: Text(_salvando ? 'Salvando…' : 'Salvar horário'),
          ),
        ],
      ),
    );
  }

  Widget _linha(int dia) {
    final aberto = _padrao.containsKey(dia);
    final turno = _turnos[dia];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(_dias[dia - 1]),
          subtitle: aberto ? null : const Text('Barbearia fechada'),
          value: turno != null,
          onChanged: !aberto || _salvando
              ? null
              : (valor) => _alterarDia(dia, valor),
        ),
        if (turno != null)
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: _salvando
                    ? null
                    : () => _editarHorario(dia, abertura: true),
                child: Text('Início ${formatarMinutos(turno.abreMin)}'),
              ),
              OutlinedButton(
                onPressed: _salvando
                    ? null
                    : () => _editarHorario(dia, abertura: false),
                child: Text('Fim ${formatarMinutos(turno.fechaMin)}'),
              ),
            ],
          ),
        const Divider(),
      ],
    );
  }
}
