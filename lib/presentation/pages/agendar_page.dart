import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/agendamento.dart';
import '../../data/models/barbearia.dart';
import '../../data/models/barbeiro.dart';
import '../../data/models/servico.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import '../state/abas.dart';
import '../widgets/mensagem_erro.dart';
import '../widgets/opcao_barbeiro.dart';
import '../widgets/opcao_chip.dart';

class AgendarPage extends StatefulWidget {
  const AgendarPage({super.key, required this.barbearia, this.servicoInicial})
      : agendamentoOriginal = null;

  AgendarPage.reagendar({super.key, required Agendamento agendamento})
      : barbearia = agendamento.barbearia,
        servicoInicial = agendamento.servico,
        agendamentoOriginal = agendamento;

  final Barbearia barbearia;
  final Servico? servicoInicial;
  final Agendamento? agendamentoOriginal;

  @override
  State<AgendarPage> createState() => _AgendarPageState();
}

class _AgendarPageState extends State<AgendarPage> {
  Servico? _servico;
  Barbeiro? _barbeiro;
  DateTime? _data;
  String? _hora;

  List<String>? _horarios;
  bool _carregandoHorarios = false;
  bool _confirmando = false;
  String? _erro;
  int _requisicao = 0;

  late final List<DateTime> _dias = _proximosDias();

  @override
  void initState() {
    super.initState();
    _servico = widget.servicoInicial;
    final original = widget.agendamentoOriginal;
    if (original != null) {
      _barbeiro = original.barbeiro;
      final dia = DateUtils.dateOnly(original.inicio);
      if (_dias.contains(dia)) {
        _data = dia;
        _carregarHorarios();
      }
    }
  }

  /// Próximos 14 dias em que a barbearia abre.
  List<DateTime> _proximosDias() {
    final hoje = DateTime.now();
    final lista = <DateTime>[];
    for (var i = 0; i < 40 && lista.length < 14; i++) {
      final dia = DateTime(hoje.year, hoje.month, hoje.day + i);
      if (widget.barbearia.diasAbertos.contains(dia.weekday)) lista.add(dia);
    }
    return lista;
  }

  bool get _podeConfirmar =>
      _servico != null &&
      _barbeiro != null &&
      _data != null &&
      _hora != null &&
      !_confirmando;

  Future<void> _carregarHorarios() async {
    _hora = null;
    final servico = _servico;
    final barbeiro = _barbeiro;
    final data = _data;

    if (servico == null || barbeiro == null || data == null) {
      setState(() => _horarios = null);
      return;
    }

    final minhaRequisicao = ++_requisicao;
    setState(() => _carregandoHorarios = true);

    List<String> livres;
    try {
      livres = await repository.horariosDisponiveis(
        barbearia: widget.barbearia,
        barbeiro: barbeiro,
        servico: servico,
        data: data,
        ignorarAgendamentoId: widget.agendamentoOriginal?.id,
      );
      final original = widget.agendamentoOriginal;
      if (original != null && DateUtils.isSameDay(original.inicio, data)) {
        livres = livres
            .where((hora) => hora != formatarHora(original.inicio))
            .toList();
      }
    } on RepositoryException catch (e) {
      if (!mounted || minhaRequisicao != _requisicao) return;
      setState(() {
        _erro = e.mensagem;
        _horarios = [];
        _carregandoHorarios = false;
      });
      return;
    }

    if (!mounted || minhaRequisicao != _requisicao) return; // resposta antiga
    setState(() {
      _horarios = livres;
      _carregandoHorarios = false;
    });
  }

  Future<void> _confirmar() async {
    if (!_podeConfirmar) return;
    setState(() {
      _confirmando = true;
      _erro = null;
    });

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final original = widget.agendamentoOriginal;
      if (original != null) {
        final data = _data!;
        final hora = _hora!;
        await repository.reagendar(original, data: data, hora: hora);
        if (!mounted) return;
        navigator.pop();
        messenger.showSnackBar(
          SnackBar(
              content: Text('Reagendado para ${formatarData(data)} às $hora.')),
        );
        return;
      }

      final agendamento = await repository.agendar(
        barbearia: widget.barbearia,
        barbeiro: _barbeiro!,
        servico: _servico!,
        data: _data!,
        hora: _hora!,
      );
      if (!mounted) return;
      abaAtual.value = 1; // abre a aba "Agendamentos"
      navigator.popUntil((rota) => rota.isFirst);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Agendamento confirmado para ${formatarData(agendamento.inicio)} '
            'às ${formatarHora(agendamento.inicio)}.',
          ),
        ),
      );
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.mensagem;
        _confirmando = false;
      });
      _carregarHorarios();
    }
  }

  Widget _titulo(String texto) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Text(
          texto,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      );

  Widget _blocoDia(DateTime dia) {
    final selecionado = _data == dia;
    return GestureDetector(
      onTap: _confirmando
          ? null
          : () {
              setState(() {
                _data = dia;
                _erro = null;
              });
              _carregarHorarios();
            },
      child: Container(
        width: 68,
        decoration: BoxDecoration(
          color: selecionado ? AppColors.destaque : AppColors.superficie,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selecionado ? AppColors.destaque : AppColors.borda,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              nomeDiaSemana(dia.weekday),
              style: TextStyle(
                fontSize: 13,
                color: selecionado
                    ? AppColors.textoSobreDestaque
                    : AppColors.suave,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              formatarDiaMes(dia),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selecionado
                    ? AppColors.textoSobreDestaque
                    : AppColors.texto,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _blocoHorarios() {
    if (_data == null || _barbeiro == null || _servico == null) {
      return const Text(
        'Escolha serviço, barbeiro e data para ver os horários.',
        style: TextStyle(color: AppColors.suave),
      );
    }
    if (_carregandoHorarios) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
    }
    final horarios = _horarios ?? [];
    if (horarios.isEmpty) {
      return Text(
        widget.agendamentoOriginal == null
            ? 'Sem horários livres neste dia. Tente outra data ou outro barbeiro.'
            : 'Sem outros horários livres neste dia. Tente outra data.',
        style: const TextStyle(color: AppColors.suave),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final h in horarios)
          OpcaoChip(
            texto: h,
            selecionado: _hora == h,
            aoSelecionar: () {
              if (!_confirmando) setState(() => _hora = h);
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.barbearia;
    final original = widget.agendamentoOriginal;

    return Scaffold(
      appBar: AppBar(title: Text(b.nome)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            original == null ? 'Novo agendamento' : 'Reagendar',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          if (_erro != null) ...[
            const SizedBox(height: 14),
            MensagemErro(_erro!),
          ],
          if (original != null) ...[
            const SizedBox(height: 8),
            Text('${original.servico.nome} · ${original.barbeiro.nome}'),
            Text(
              'Horário atual: ${formatarData(original.inicio)} '
              'às ${formatarHora(original.inicio)}',
              style: const TextStyle(color: AppColors.suave),
            ),
          ] else ...[
            _titulo('Serviço'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in b.servicos)
                  OpcaoChip(
                    texto:
                        '${s.nome} · ${s.duracaoMin} min · ${formatarPreco(s.preco)}',
                    selecionado: _servico?.id == s.id,
                    aoSelecionar: () {
                      setState(() {
                        _servico = s;
                        _erro = null;
                      });
                      _carregarHorarios();
                    },
                  ),
              ],
            ),
            _titulo('Barbeiro'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final barbeiro in b.barbeiros)
                  OpcaoBarbeiro(
                    barbeiro: barbeiro,
                    selecionado: _barbeiro?.id == barbeiro.id,
                    aoSelecionar: () {
                      setState(() {
                        _barbeiro = barbeiro;
                        _erro = null;
                      });
                      _carregarHorarios();
                    },
                  ),
              ],
            ),
          ],
          _titulo('Data'),
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _dias.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) => _blocoDia(_dias[i]),
            ),
          ),
          _titulo('Horário'),
          _blocoHorarios(),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _podeConfirmar ? _confirmar : null,
            child: _confirmando
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Text(
                    original == null
                        ? 'Confirmar agendamento'
                        : 'Confirmar novo horário',
                  ),
          ),
        ],
      ),
    );
  }
}
