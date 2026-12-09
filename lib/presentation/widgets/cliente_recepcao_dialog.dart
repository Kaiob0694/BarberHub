import 'package:flutter/material.dart';

import '../../core/utils/whatsapp.dart';
import '../../data/models/cliente_recepcao.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import 'mensagem_erro.dart';

class ClienteRecepcaoDialog extends StatefulWidget {
  const ClienteRecepcaoDialog({super.key, required this.cadastro});

  final bool cadastro;

  @override
  State<ClienteRecepcaoDialog> createState() => _ClienteRecepcaoDialogState();
}

class _ClienteRecepcaoDialogState extends State<ClienteRecepcaoDialog> {
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _telefone = TextEditingController();
  late bool _cadastro = widget.cadastro;
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    super.dispose();
  }

  Future<void> _continuar() async {
    if (_salvando || !_form.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final cliente = _cadastro
          ? await repository.cadastrarClienteRecepcao(
              _nome.text, _telefone.text)
          : await repository.buscarClienteRecepcao(_telefone.text);
      if (!mounted) return;
      if (cliente != null) {
        Navigator.of(context).pop<ClienteRecepcao>(cliente);
        return;
      }
      setState(() => _erro = 'Nenhum cliente encontrado com esse telefone.');
    } on RepositoryException catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _trocarModo() {
    setState(() {
      _cadastro = !_cadastro;
      _erro = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_salvando,
      child: AlertDialog(
        title: Text(_cadastro ? 'Cadastrar cliente' : 'Buscar cliente'),
        scrollable: true,
        content: SizedBox(
          width: 360,
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_erro != null) MensagemErro(_erro!),
                if (_cadastro) ...[
                  TextFormField(
                    controller: _nome,
                    enabled: !_salvando,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration:
                        const InputDecoration(labelText: 'Nome do cliente'),
                    validator: (valor) {
                      final nome = valor?.trim() ?? '';
                      return nome.length < 2 || nome.length > 100
                          ? 'Informe um nome com 2 a 100 caracteres.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _telefone,
                  enabled: !_salvando,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Telefone com DDD',
                    hintText: '(11) 99999-0000',
                  ),
                  validator: (valor) {
                    final numero = normalizarWhatsapp(valor ?? '');
                    return numero == null || numero.isEmpty
                        ? 'Informe um telefone válido com DDD.'
                        : null;
                  },
                  onFieldSubmitted: (_) => _continuar(),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _salvando ? null : _trocarModo,
                  child: Text(_cadastro
                      ? 'Buscar cliente existente'
                      : 'Cadastrar cliente'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _salvando ? null : () => Navigator.of(context).pop(),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: _salvando ? null : _continuar,
            child: Text(
              _salvando
                  ? 'Aguarde…'
                  : _cadastro
                      ? 'Salvar cliente'
                      : 'Buscar',
            ),
          ),
        ],
      ),
    );
  }
}
