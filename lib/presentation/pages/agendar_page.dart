import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/whatsapp.dart';
import '../../data/models/agendamento.dart';
import '../../data/models/barbearia.dart';
import '../../data/models/barbeiro.dart';
import '../../data/models/cliente_recepcao.dart';
import '../../data/models/servico.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import '../state/abas.dart';
import '../widgets/cliente_recepcao_dialog.dart';
import '../widgets/mensagem_erro.dart';
import '../widgets/opcao_barbeiro.dart';
import '../widgets/opcao_chip.dart';

class AgendarPage extends StatefulWidget {
  const AgendarPage({super.key, required this.barbearia, this.servicoInicial})
      : agendamentoOriginal = null,
        pelaRecepcao = false,
        dataInicial = null,
        barbeiroInicial = null,
        clienteInicial = null;

  AgendarPage.reagendar({super.key, required Agendamento agendamento})
      : barbearia = agendamento.barbearia,
        servicoInicial = agendamento.servico,
        agendamentoOriginal = agendamento,
        pelaRecepcao = false,
        dataInicial = null,
        barbeiroInicial = null,
        clienteInicial = null;

  const AgendarPage.recepcao({
    super.key,
    required this.barbearia,
    required this.dataInicial,
    this.agendamentoOriginal,
    this.barbeiroInicial,
    this.clienteInicial,
  })  : servicoInicial = null,
        pelaRecepcao = true;

  final Barbearia barbearia;
  final Servico? servicoInicial;
  final Agendamento? agendamentoOriginal;
  final bool pelaRecepcao;
  final DateTime? dataInicial;
  final Barbeiro? barbeiroInicial;
  final ClienteRecepcao? clienteInicial;

  @override
  State<AgendarPage> createState() => _AgendarPageState();
}

class _AgendarPageState extends State<AgendarPage> {
  Servico? _servico;
  Barbeiro? _barbeiro;
  DateTime? _data;
  String? _hora;
  String _clienteEmail = '';
  ClienteRecepcao? _clientePresencial;
  static final _formatoEmail = RegExp(r'^[^@\s]+@[^@\s]+$');

  List<String>? _horarios;
  bool _carregandoHorarios = false;
  bool _confirmando = false;
  String? _erro;
  int _requisicao = 0;

  late final List<DateTime> _dias = _proximosDias();

  @override
  void initState() {
    super.initState();
    final original = widget.agendamentoOriginal;
    _servico = original?.servico ?? widget.servicoInicial;
    _barbeiro = original?.barbeiro ?? widget.barbeiroInicial;
    _clientePresencial = widget.clienteInicial;
    final inicio = original?.inicio ?? widget.dataInicial;
    if (inicio != null) {
      final dia = DateUtils.dateOnly(inicio);
      if (widget.pelaRecepcao ? _dataPermitida(dia) : _dias.contains(dia)) {
        _data = dia;
        if (_barbeiro != null && _servico != null) _carregarHorarios();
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

  DateTime get _hoje => DateUtils.dateOnly(DateTime.now());
  DateTime get _ultimaData => DateUtils.addDaysToDate(_hoje, 60);

  bool _dataPermitida(DateTime dia) =>
      !dia.isBefore(_hoje) &&
      !dia.isAfter(_ultimaData) &&
      widget.barbearia.diasAbertos.contains(dia.weekday);

  Future<void> _escolherData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: _hoje,
      lastDate: _ultimaData,
      selectableDayPredicate: _dataPermitida,
      helpText: 'Escolher data do agendamento',
      cancelText: 'Voltar',
      confirmText: 'Selecionar',
    );
    if (!mounted || data == null) return;
    setState(() {
      _data = data;
      _erro = null;
    });
    _carregarHorarios();
  }

  bool get _clienteNovo =>
      widget.pelaRecepcao && widget.agendamentoOriginal == null;

  Color get _textoAuxiliar => widget.pelaRecepcao
      ? Theme.of(context).colorScheme.onSurfaceVariant
      : AppColors.suave;

  Future<void> _escolherCliente({required bool cadastro}) async {
    final cliente = await showDialog<ClienteRecepcao>(
      context: context,
      builder: (_) => ClienteRecepcaoDialog(cadastro: cadastro),
    );
    if (!mounted || cliente == null) return;
    setState(() {
      _clientePresencial = cliente;
      _clienteEmail = '';
      _erro = null;
    });
  }

  bool get _podeConfirmar =>
      _servico != null &&
      _barbeiro != null &&
      _data != null &&
      _hora != null &&
      (!_clienteNovo ||
          _clientePresencial != null ||
          _formatoEmail.hasMatch(_clienteEmail)) &&
      !_confirmando;

  Future<void> _carregarHorarios({String? manterHora}) async {
    final minhaRequisicao = ++_requisicao;
    _hora = null;
    final servico = _servico;
    final barbeiro = _barbeiro;
    final data = _data;

    if (servico == null || barbeiro == null || data == null) {
      setState(() {
        _horarios = null;
        _carregandoHorarios = false;
      });
      return;
    }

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
      if (widget.pelaRecepcao && DateUtils.isSameDay(data, _ultimaData)) {
        final limite =
            formatarHora(DateTime.now().add(const Duration(days: 60)));
        livres = livres.where((hora) => hora.compareTo(limite) <= 0).toList();
      }
      final original = widget.agendamentoOriginal;
      if (original != null &&
          barbeiro.id == original.barbeiro.id &&
          servico.id == original.servico.id &&
          DateUtils.isSameDay(original.inicio, data)) {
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
      _hora = livres.contains(manterHora) ? manterHora : null;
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
      if (widget.pelaRecepcao) {
        final data = _data!;
        final hora = _hora!;
        await repository.salvarAgendamentoRecepcao(
          barbeiroId: _barbeiro!.id,
          servicoId: _servico!.id,
          data: data,
          hora: hora,
          clienteEmail:
              _clienteNovo && _clientePresencial == null ? _clienteEmail : null,
          clienteRecepcaoId: _clientePresencial?.id,
          original: original,
        );
        if (!mounted) return;
        navigator.pop(data);
        final acao = original == null ? 'Agendado' : 'Reagendado';
        messenger.showSnackBar(SnackBar(
          content: Text('$acao para ${formatarData(data)} às $hora.'),
        ));
        return;
      }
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
      _carregarHorarios(manterHora: widget.pelaRecepcao ? _hora : null);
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
      return Text(
        'Escolha serviço, barbeiro e data para ver os horários.',
        style: TextStyle(color: _textoAuxiliar),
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
        widget.agendamentoOriginal == null || widget.pelaRecepcao
            ? 'Sem horários livres neste dia. Tente outra data ou outro barbeiro.'
            : 'Sem outros horários livres neste dia. Tente outra data.',
        style: TextStyle(color: _textoAuxiliar),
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

  Widget _campoCliente() {
    final cliente = _clientePresencial;
    if (cliente != null) {
      final cores = Theme.of(context).colorScheme;
      return Container(
        decoration: BoxDecoration(
          color: cores.primaryContainer,
          borderRadius: BorderRadius.circular(10),
        ),
        child: ListTile(
          leading: Icon(Icons.person_outline, color: cores.onPrimaryContainer),
          title: Text(cliente.nome),
          subtitle: Text(formatarWhatsapp(cliente.telefone)),
          trailing: IconButton(
            tooltip: 'Trocar cliente',
            icon: const Icon(Icons.close),
            onPressed: _confirmando
                ? null
                : () => setState(() {
                      _clientePresencial = null;
                      _erro = null;
                    }),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          enabled: !_confirmando,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          textCapitalization: TextCapitalization.none,
          decoration: const InputDecoration(
            labelText: 'E-mail do cliente',
            hintText: 'E-mail de uma conta do BarberHub',
          ),
          onChanged: (valor) => setState(() {
            _clienteEmail = valor.trim();
            _erro = null;
          }),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed:
                  _confirmando ? null : () => _escolherCliente(cadastro: false),
              icon: const Icon(Icons.search, size: 18),
              label: const Text('Buscar por telefone'),
            ),
            TextButton.icon(
              onPressed:
                  _confirmando ? null : () => _escolherCliente(cadastro: true),
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
              label: const Text('Cadastrar cliente'),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.barbearia;
    final original = widget.agendamentoOriginal;
    final servicos = [
      for (final s in b.servicos)
        if (original != null && s.id == original.servico.id)
          original.servico
        else
          s,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(b.nome)),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: widget.pelaRecepcao ? 720 : double.infinity,
          ),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                original == null ? 'Novo agendamento' : 'Reagendar',
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              if (_erro != null) ...[
                const SizedBox(height: 14),
                MensagemErro(_erro!),
              ],
              if (_clienteNovo) ...[
                _titulo('Cliente'),
                _campoCliente(),
              ],
              if (original != null) ...[
                const SizedBox(height: 8),
                if (widget.pelaRecepcao) Text(original.clienteNome),
                Text('${original.servico.nome} · ${original.barbeiro.nome}'),
                Text(
                  'Horário atual: ${formatarData(original.inicio)} '
                  'às ${formatarHora(original.inicio)}',
                  style: TextStyle(color: _textoAuxiliar),
                ),
              ],
              if (original == null || widget.pelaRecepcao) ...[
                _titulo('Serviço'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in servicos)
                      OpcaoChip(
                        texto:
                            '${s.nome} · ${s.duracaoMin} min · ${formatarPreco(s.preco)}',
                        selecionado: _servico?.id == s.id,
                        aoSelecionar: () {
                          if (_confirmando) return;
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
                          if (_confirmando) return;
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
              if (widget.pelaRecepcao)
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _confirmando ? null : _escolherData,
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(
                        _data == null ? 'Escolher data' : formatarData(_data!)),
                  ),
                )
              else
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
        ),
      ),
    );
  }
}
