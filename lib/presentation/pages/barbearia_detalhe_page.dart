import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/barbearia.dart';
import '../widgets/avatar_barbeiro.dart';
import '../widgets/foto_barbearia.dart';
import '../widgets/info_linha.dart';
import 'agendar_page.dart';

class BarbeariaDetalhePage extends StatelessWidget {
  const BarbeariaDetalhePage({super.key, required this.barbearia});

  final Barbearia barbearia;

  @override
  Widget build(BuildContext context) {
    final b = barbearia;
    final dias = (b.diasAbertos.toList()..sort()).map(nomeDiaSemana).join(', ');
    final podeAgendar = b.servicos.isNotEmpty && b.barbeiros.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: Text(b.nome)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (b.totalFotos > 0) ...[
            SizedBox(
              height: 200,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: b.totalFotos,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => ampliarFoto(context, b, i),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Image(
                        image: imagemDaFoto(b, i),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            InicialBarbearia(nome: b.nome),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            b.nome,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          if (b.descricao.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              b.descricao,
              style: const TextStyle(color: Color(0xFFC4C4CC), height: 1.4),
            ),
          ],
          const SizedBox(height: 10),
          InfoLinha(icone: Icons.place_outlined, texto: '${b.endereco} · ${b.cidade}'),
          InfoLinha(
            icone: Icons.schedule,
            texto:
                '$dias · ${formatarMinutos(b.abreMin)} às ${formatarMinutos(b.fechaMin)}',
          ),
          InfoLinha(icone: Icons.phone_outlined, texto: b.telefone),
          const SizedBox(height: 22),
          const Text(
            'Serviços',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          if (!podeAgendar)
            const Text(
              'Esta barbearia ainda não tem serviços ou barbeiros disponíveis.',
              style: TextStyle(color: AppColors.suave),
            )
          else
            for (final s in b.servicos)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.superficie,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borda),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.nome,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${s.duracaoMin} min · ${formatarPreco(s.preco)}',
                            style: const TextStyle(
                              color: AppColors.suave,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              AgendarPage(barbearia: b, servicoInicial: s),
                        ),
                      ),
                      child: const Text('Agendar'),
                    ),
                  ],
                ),
              ),
          const SizedBox(height: 14),
          const Text(
            'Barbeiros',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: b.barbeiros.length,
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemBuilder: (context, i) {
                final barbeiro = b.barbeiros[i];
                return SizedBox(
                  width: 84,
                  child: Column(
                    children: [
                      AvatarBarbeiro(
                        barbeiro: barbeiro,
                        tamanho: 72,
                        aoTocar: barbeiro.temFoto
                            ? () => ampliarFotoBarbeiro(context, barbeiro)
                            : null,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        barbeiro.nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
