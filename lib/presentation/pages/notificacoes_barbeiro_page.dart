import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/agendamento.dart';
import '../../data/models/aviso_agendamento.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import '../widgets/mensagem_erro.dart';
import 'dia_agenda_page.dart';

class NotificacoesBarbeiroPage extends StatefulWidget {
  const NotificacoesBarbeiroPage({super.key, required this.abrirConfiguracoes});

  final VoidCallback abrirConfiguracoes;

  @override
  State<NotificacoesBarbeiroPage> createState() =>
      _NotificacoesBarbeiroPageState();
}

class _NotificacoesBarbeiroPageState extends State<NotificacoesBarbeiroPage> {
  static const _tamanhoPagina = 30;
  List<AvisoAgendamento>? _avisos;
  String? _erro;
  bool _temMais = false;
  bool _carregando = false;
  bool _salvando = false;
  int _requisicao = 0;

  @override
  void initState() {
    super.initState();
    repository.addListener(_atualizar);
    _atualizar();
  }

  @override
  void dispose() {
    repository.removeListener(_atualizar);
    super.dispose();
  }

  Future<void> _atualizar() => _carregar();

  Future<void> _carregar({bool anteriores = false}) async {
    if (anteriores && _carregando) return;
    final requisicao = ++_requisicao;
    final anterioresCarregados =
        anteriores ? _avisos! : const <AvisoAgendamento>[];

    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final pagina = await repository.listarAvisos(
        antesDe: anteriores ? anterioresCarregados.last.id : null,
        limite: _tamanhoPagina + 1,
      );
      if (!mounted || requisicao != _requisicao) return;
      setState(() {
        _avisos = [...anterioresCarregados, ...pagina.take(_tamanhoPagina)];
        _temMais = pagina.length > _tamanhoPagina;
      });
    } on RepositoryException catch (e) {
      if (!mounted || requisicao != _requisicao) return;
      setState(() => _erro = e.mensagem);
    } finally {
      if (mounted && requisicao == _requisicao) {
        setState(() => _carregando = false);
      }
    }
  }

  Future<void> _marcar(AvisoAgendamento aviso, {bool todos = false}) async {
    if (_salvando) return;
    setState(() => _salvando = true);
    try {
      if (todos || !aviso.lido) {
        await repository.marcarAvisoLido(aviso.id, incluirAnteriores: todos);
      }
      if (!mounted || todos) return;
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => DiaAgendaPage(dia: DateUtils.dateOnly(aviso.inicio)),
        ),
      );
    } on RepositoryException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.mensagem)),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final avisos = _avisos;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificações'),
        actions: [
          IconButton(
            tooltip: 'Configurar push e WhatsApp',
            onPressed: widget.abrirConfiguracoes,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: avisos == null && _carregando
              ? const CircularProgressIndicator()
              : RefreshIndicator(
                  onRefresh: _atualizar,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_erro != null) ...[
                        MensagemErro(_erro!),
                        TextButton(
                          onPressed: _atualizar,
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                      if (avisos != null && avisos.isNotEmpty) ...[
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _salvando
                                ? null
                                : () => _marcar(avisos.first, todos: true),
                            child: const Text('Marcar todas como lidas'),
                          ),
                        ),
                        for (final aviso in avisos) _item(aviso),
                        if (_temMais)
                          TextButton(
                            onPressed: _carregando
                                ? null
                                : () => _carregar(anteriores: true),
                            child: Text(
                              _carregando ? 'Carregando…' : 'Ver anteriores',
                            ),
                          ),
                      ] else if (_erro == null)
                        const Padding(
                          padding: EdgeInsets.only(top: 40),
                          child: Text(
                            'Novos agendamentos aparecerão aqui.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.suave),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _item(AvisoAgendamento aviso) {
    final cliente = aviso.clienteNome.trim();
    final criado = aviso.criadoEm.toLocal();
    final situacao = aviso.status == StatusAgendamento.agendado
        ? ''
        : ' · ${aviso.status.rotulo}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: aviso.lido ? AppColors.superficie : AppColors.superficie2,
        borderRadius: BorderRadius.circular(12),
        child: Semantics(
          label: aviso.lido ? null : 'Notificação não lida',
          child: ListTile(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            leading: CircleAvatar(
              backgroundColor: AppColors.borda,
              foregroundColor: AppColors.destaque,
              child: Text(cliente.isEmpty
                  ? '?'
                  : cliente.characters.first.toUpperCase()),
            ),
            title: Text(
              '${aviso.clienteNome} agendou com você',
              style: TextStyle(
                fontWeight: aviso.lido ? FontWeight.w500 : FontWeight.w700,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(aviso.servicoNome),
                Text(
                  '${formatarData(aviso.inicio)} às ${formatarHora(aviso.inicio)}$situacao',
                ),
                const SizedBox(height: 4),
                Text(
                  'Reserva feita em ${formatarData(criado)} às ${formatarHora(criado)}',
                  style: const TextStyle(color: AppColors.suave, fontSize: 12),
                ),
              ],
            ),
            trailing: aviso.lido
                ? const Icon(Icons.chevron_right, size: 18)
                : const Icon(Icons.circle, size: 9, color: AppColors.destaque),
            onTap: _salvando ? null : () => _marcar(aviso),
          ),
        ),
      ),
    );
  }
}
