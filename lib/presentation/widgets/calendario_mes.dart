import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

const List<String> _meses = [
  'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho',
  'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro',
];

const List<String> _cabecalho = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];

/// Calendário de um mês. Os dias com clientes marcados ficam destacados,
/// com a quantidade embaixo do número.
class CalendarioMes extends StatelessWidget {
  const CalendarioMes({
    super.key,
    required this.mes,
    required this.marcados,
    required this.aoMudarMes,
    required this.aoTocarDia,
  });

  /// Qualquer data dentro do mês mostrado.
  final DateTime mes;

  /// Dia do mês -> quantidade de agendamentos.
  final Map<int, int> marcados;

  final ValueChanged<DateTime> aoMudarMes;
  final ValueChanged<DateTime> aoTocarDia;

  @override
  Widget build(BuildContext context) {
    // Semana começando no domingo: quantas casas ficam vazias antes do dia 1.
    final vazias = DateTime(mes.year, mes.month).weekday % 7;
    final totalDias = DateTime(mes.year, mes.month + 1, 0).day;
    final semanas = ((vazias + totalDias) / 7).ceil();

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Mês anterior',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => aoMudarMes(DateTime(mes.year, mes.month - 1)),
            ),
            Expanded(
              child: Text(
                '${_meses[mes.month - 1]} ${mes.year}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Próximo mês',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => aoMudarMes(DateTime(mes.year, mes.month + 1)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final nome in _cabecalho)
              Expanded(
                child: Text(
                  nome,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.suave, fontSize: 12),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var semana = 0; semana < semanas; semana++)
          Row(
            children: [
              for (var coluna = 0; coluna < 7; coluna++)
                Expanded(
                  child: _casa(semana * 7 + coluna - vazias + 1, totalDias),
                ),
            ],
          ),
      ],
    );
  }

  Widget _casa(int numero, int totalDias) {
    if (numero < 1 || numero > totalDias) return const SizedBox(height: 60);

    final quantidade = marcados[numero] ?? 0;
    final marcado = quantidade > 0;
    final agora = DateTime.now();
    final ehHoje = mes.year == agora.year &&
        mes.month == agora.month &&
        numero == agora.day;
    final cor = marcado ? AppColors.textoSobreDestaque : AppColors.texto;

    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: marcado ? AppColors.destaque : AppColors.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: ehHoje ? AppColors.texto : AppColors.borda,
            width: ehHoje ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => aoTocarDia(DateTime(mes.year, mes.month, numero)),
          child: SizedBox(
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$numero',
                  style: TextStyle(
                    color: cor,
                    fontSize: 16,
                    fontWeight: marcado ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
                if (marcado)
                  Text(
                    '$quantidade',
                    semanticsLabel: '$quantidade agendados',
                    style: TextStyle(color: cor, fontSize: 11),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
