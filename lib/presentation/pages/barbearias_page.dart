import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/barbearia.dart';
import '../../data/repositories/repository_provider.dart';
import '../widgets/avatar_barbeiro.dart';
import '../widgets/foto_barbearia.dart';
import '../widgets/info_linha.dart';
import 'barbearia_detalhe_page.dart';

class BarbeariasPage extends StatefulWidget {
  const BarbeariasPage({super.key});

  @override
  State<BarbeariasPage> createState() => _BarbeariasPageState();
}

class _BarbeariasPageState extends State<BarbeariasPage> {
  final _busca = TextEditingController();
  late Future<List<Barbearia>> _futuro = repository.listarBarbearias();

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  void _buscar(String texto) {
    setState(() {
      _futuro = repository.listarBarbearias(busca: texto);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _busca,
            onChanged: _buscar,
            style: const TextStyle(color: AppColors.texto),
            decoration: InputDecoration(
              hintText: 'Buscar por nome, bairro ou cidade',
              hintStyle: const TextStyle(color: AppColors.suave),
              prefixIcon: const Icon(Icons.search, color: AppColors.suave),
              filled: true,
              fillColor: AppColors.superficie,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.borda),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.borda),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.destaque),
              ),
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Barbearia>>(
            future: _futuro,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return const Center(
                  child: Text(
                    'Não foi possível carregar as barbearias.',
                    style: TextStyle(color: AppColors.suave),
                  ),
                );
              }
              final lista = snapshot.data ?? [];
              if (lista.isEmpty) {
                return const Center(
                  child: Text(
                    'Nenhuma barbearia encontrada.',
                    style: TextStyle(color: AppColors.suave),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: lista.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, i) => _BarbeariaCard(barbearia: lista[i]),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BarbeariaCard extends StatelessWidget {
  const _BarbeariaCard({required this.barbearia});

  final Barbearia barbearia;

  @override
  Widget build(BuildContext context) {
    final b = barbearia;
    final preco = b.precoMinimo;

    return Material(
      color: AppColors.superficie,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => BarbeariaDetalhePage(barbearia: b)),
        ),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borda),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 140,
                width: double.infinity,
                child: b.totalFotos == 0
                    ? InicialBarbearia(nome: b.nome)
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          Image(
                            image: imagemDaFoto(b, 0),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                InicialBarbearia(nome: b.nome),
                          ),
                          if (b.totalFotos > 1)
                            Positioned(
                              right: 8,
                              bottom: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.photo_library_outlined, size: 14),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${b.totalFotos}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.nome,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    InfoLinha(
                      icone: Icons.place_outlined,
                      texto: '${b.endereco} · ${b.cidade}',
                    ),
                    InfoLinha(
                      icone: Icons.schedule,
                      texto:
                          '${formatarMinutos(b.abreMin)} às ${formatarMinutos(b.fechaMin)}',
                    ),
                    if (b.barbeiros.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _BarbeirosResumo(barbearia: b),
                    ],
                    if (preco != null) ...[
                      const SizedBox(height: 8),
                      Text.rich(
                        TextSpan(
                          style: const TextStyle(color: AppColors.suave, fontSize: 14),
                          children: [
                            const TextSpan(text: 'a partir de '),
                            TextSpan(
                              text: formatarPreco(preco),
                              style: const TextStyle(
                                color: AppColors.destaque,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fotos de perfil dos barbeiros (até 4, sobrepostas) + quantos atendem.
class _BarbeirosResumo extends StatelessWidget {
  const _BarbeirosResumo({required this.barbearia});

  final Barbearia barbearia;

  @override
  Widget build(BuildContext context) {
    const tamanho = 30.0;
    const avanco = 20.0;
    final barbeiros = barbearia.barbeiros;
    final mostrados = barbeiros.take(4).toList();
    final total = barbeiros.length;

    return Row(
      children: [
        SizedBox(
          width: tamanho + (mostrados.length - 1) * avanco,
          height: tamanho,
          child: Stack(
            children: [
              for (var i = 0; i < mostrados.length; i++)
                Positioned(
                  left: i * avanco,
                  child: AvatarBarbeiro(barbeiro: mostrados[i], tamanho: tamanho),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          total == 1 ? '1 barbeiro' : '$total barbeiros',
          style: const TextStyle(color: AppColors.suave, fontSize: 13),
        ),
      ],
    );
  }
}
