import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import '../widgets/mensagem_erro.dart';
import '../widgets/opcao_chip.dart';
import 'painel_barbeiro_page.dart';

class CadastrarBarbeariaPage extends StatefulWidget {
  const CadastrarBarbeariaPage({super.key});

  @override
  State<CadastrarBarbeariaPage> createState() => _CadastrarBarbeariaPageState();
}

class _CadastrarBarbeariaPageState extends State<CadastrarBarbeariaPage> {
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _endereco = TextEditingController();
  final _cidade = TextEditingController();
  final _telefone = TextEditingController();
  final _abre = TextEditingController(text: '9');
  final _fecha = TextEditingController(text: '19');
  final _servico = TextEditingController(text: 'Corte de cabelo');
  final _duracao = TextEditingController(text: '30');
  final _preco = TextEditingController(text: '40');
  final Set<int> _dias = {1, 2, 3, 4, 5, 6};
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    for (final c in [
      _nome,
      _endereco,
      _cidade,
      _telefone,
      _abre,
      _fecha,
      _servico,
      _duracao,
      _preco,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_salvando || !_form.currentState!.validate()) return;
    final abre = int.parse(_abre.text.trim());
    final fecha = int.parse(_fecha.text.trim());
    if (abre >= fecha || _dias.isEmpty) {
      setState(() => _erro = 'Confira o horário e os dias de atendimento.');
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await repository.cadastrarBarbearia(
        nome: _nome.text,
        endereco: _endereco.text,
        cidade: _cidade.text,
        telefone: _telefone.text,
        abreMin: abre * 60,
        fechaMin: fecha * 60,
        dias: _dias,
        servico: _servico.text,
        duracaoMin: int.parse(_duracao.text.trim()),
        preco: double.parse(_preco.text.trim().replaceAll(',', '.')),
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const PainelBarbeiroPage()),
        (route) => false,
      );
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.mensagem;
        _salvando = false;
      });
    }
  }

  Widget _campo(
    TextEditingController controle,
    String rotulo, {
    bool Function(String)? valido,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controle,
        decoration: InputDecoration(
          labelText: rotulo,
          border: const OutlineInputBorder(),
        ),
        validator: (v) {
          final texto = (v ?? '').trim();
          if (texto.isEmpty) return 'Preencha este campo.';
          if (valido != null && !valido(texto)) return 'Valor inválido.';
          return null;
        },
      ),
    );
  }

  static bool _hora(String t) {
    final n = int.tryParse(t);
    return n != null && n >= 0 && n <= 24;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cadastrar minha barbearia')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_erro != null) MensagemErro(_erro!),
              _campo(_nome, 'Nome da barbearia'),
              _campo(_endereco, 'Endereço'),
              _campo(_cidade, 'Cidade'),
              _campo(_telefone, 'Telefone'),
              _campo(_abre, 'Abre às (hora, ex.: 9)', valido: _hora),
              _campo(_fecha, 'Fecha às (hora, ex.: 19)', valido: _hora),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var d = 1; d <= 7; d++)
                    OpcaoChip(
                      texto: nomeDiaSemana(d),
                      selecionado: _dias.contains(d),
                      aoSelecionar: () => setState(() {
                        if (!_dias.remove(d)) _dias.add(d);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              _campo(_servico, 'Primeiro serviço'),
              _campo(
                _duracao,
                'Duração (minutos)',
                valido: (t) => (int.tryParse(t) ?? 0) > 0,
              ),
              _campo(
                _preco,
                'Preço (R\$)',
                valido: (t) =>
                    (double.tryParse(t.replaceAll(',', '.')) ?? -1) >= 0,
              ),
              FilledButton(
                onPressed: _salvando ? null : _salvar,
                child: Text(_salvando ? 'Salvando...' : 'Cadastrar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
