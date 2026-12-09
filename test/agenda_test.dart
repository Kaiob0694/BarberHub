import 'package:barber_hub/core/utils/formatters.dart';
import 'package:barber_hub/data/models/agendamento.dart';
import 'package:barber_hub/data/repositories/app_repository.dart';
import 'package:barber_hub/data/repositories/mock_app_repository.dart';
import 'package:barber_hub/data/repositories/repository_provider.dart';
import 'package:barber_hub/presentation/pages/dia_agenda_page.dart';
import 'package:barber_hub/presentation/pages/meus_agendamentos_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime _proximoDiaAberto(Set<int> diasAbertos) {
  final hoje = DateTime.now();
  var dia = DateTime(hoje.year, hoje.month, hoje.day + 1);
  while (!diasAbertos.contains(dia.weekday)) {
    dia = DateTime(dia.year, dia.month, dia.day + 1);
  }
  return dia;
}

void main() {
  test('reagendamento em conflito mantém a reserva original', () async {
    final dados = MockAppRepository();
    addTearDown(dados.dispose);
    await dados.entrar('demo@barbearia.com', '12345678');
    final barbearia = (await dados.listarBarbearias()).first;
    final barbeiro = barbearia.barbeiros.first;
    final servico = barbearia.servicos.first;
    final dia = _proximoDiaAberto(barbearia.diasAbertos);

    final original = await dados.agendar(
      barbearia: barbearia,
      barbeiro: barbeiro,
      servico: servico,
      data: dia,
      hora: '15:00',
    );
    await dados.agendar(
      barbearia: barbearia,
      barbeiro: barbeiro,
      servico: servico,
      data: dia,
      hora: '16:00',
    );

    await expectLater(
      dados.reagendar(original, data: dia, hora: '16:00'),
      throwsA(isA<RepositoryException>()),
    );
    final reserva = (await dados.meusAgendamentos()).singleWhere(
      (a) => a.id == original.id,
    );
    expect(reserva.inicio.hour, 15);
    expect(reserva.status, StatusAgendamento.agendado);
  });

  testWidgets('cliente pode trocar o horário em Meus agendamentos', (
    tester,
  ) async {
    final dia = await tester.runAsync(() async {
      await repository.entrar('demo@barbearia.com', '12345678');
      final barbearia = (await repository.listarBarbearias()).first;
      final dia = _proximoDiaAberto(barbearia.diasAbertos);
      await repository.agendar(
        barbearia: barbearia,
        barbeiro: barbearia.barbeiros.first,
        servico: barbearia.servicos.first,
        data: dia,
        hora: '15:00',
      );
      return dia;
    });
    addTearDown(repository.sair);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: MeusAgendamentosPage())),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reagendar'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ChoiceChip, '15:00'), findsNothing);
    final horario = find.widgetWithText(ChoiceChip, '15:30');
    await tester.ensureVisible(horario);
    await tester.pumpAndSettle();
    await tester.tap(horario);
    await tester.pump();
    expect(tester.widget<ChoiceChip>(horario).selected, isTrue);

    final confirmar = find.widgetWithText(
      FilledButton,
      'Confirmar novo horário',
    );
    await tester.ensureVisible(confirmar);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(confirmar).onPressed, isNotNull);
    await tester.tap(confirmar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    final data = formatarData(dia!);
    expect(find.text('$data às 15:30 · com Carlos'), findsOneWidget);
    expect(find.text('$data às 15:00 · com Carlos'), findsNothing);
  });

  testWidgets('barbeiro pode concluir e marcar falta na agenda do dia', (
    tester,
  ) async {
    final hoje = DateTime.now();
    final ontem = DateTime(hoje.year, hoje.month, hoje.day - 1);
    final dia =
        ontem.weekday == DateTime.sunday
            ? DateTime(hoje.year, hoje.month, hoje.day - 2)
            : ontem;
    await tester.runAsync(
      () => repository.entrar('barbeiro@barbearia.com', '12345678'),
    );
    addTearDown(repository.sair);

    await tester.pumpWidget(MaterialApp(home: DiaAgendaPage(dia: dia)));
    await tester.pumpAndSettle();
    expect(find.text('Aguardando registro'), findsNWidgets(2));
    await tester.tap(find.text('Concluir atendimento').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Concluir atendimento'));
    await tester.pumpAndSettle();

    expect(find.text('Concluído'), findsOneWidget);
    await tester.tap(find.text('Marcar falta'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Marcar falta'));
    await tester.pumpAndSettle();

    expect(find.text('Falta'), findsOneWidget);
    expect(find.text('Aguardando registro'), findsNothing);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
