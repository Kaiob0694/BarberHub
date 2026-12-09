import 'package:barber_hub/app.dart';
import 'package:barber_hub/core/utils/formatters.dart';
import 'package:barber_hub/data/repositories/repository_provider.dart';
import 'package:barber_hub/presentation/widgets/opcao_barbeiro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('recepção marca e reagenda com outro serviço e barbeiro', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 900);
    addTearDown(() {
      tester.view.reset();
      repository.sair();
    });
    await tester.runAsync(
      () => repository.entrar('recepcao@barbearia.com', '12345678'),
    );
    await tester.pumpWidget(const BarberApp());
    await tester.pumpAndSettle();

    final unidade = await repository.barbeariaDaRecepcao();
    var dia = DateUtils.dateOnly(DateTime.now());
    do {
      dia = DateUtils.addDaysToDate(dia, 1);
      await tester.tap(find.byTooltip('Próximo dia'));
      await tester.pumpAndSettle();
    } while (!unidade.diasAbertos.contains(dia.weekday));

    await tester.tap(find.text('Marcar horário'));
    await tester.pumpAndSettle();
    expect(find.text(formatarData(dia)), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'demo@barbearia.com');
    await tester.tap(find.textContaining('Corte de cabelo ·'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OpcaoBarbeiro, 'Carlos'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    final horario = find.widgetWithText(ChoiceChip, '15:00');
    await tester.ensureVisible(horario);
    await tester.pumpAndSettle();
    await tester.tap(horario);
    await tester.pump();
    final confirmar = find.widgetWithText(
      FilledButton,
      'Confirmar agendamento',
    );
    await tester.ensureVisible(confirmar);
    await tester.pumpAndSettle();
    await tester.tap(confirmar);
    await tester.pumpAndSettle();

    final reserva = (await repository.agendaDaRecepcao(dia))
        .singleWhere((a) => a.clienteNome == 'Cliente Demo');
    expect(reserva.barbeiro.nome, 'Carlos');
    expect(reserva.servico.nome, 'Corte de cabelo');

    final editar = find.byTooltip('Reagendar Cliente Demo');
    await tester.ensureVisible(editar);
    await tester.pumpAndSettle();
    await tester.tap(editar);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.textContaining('Barba · 30 min ·'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OpcaoBarbeiro, 'Rafael'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    final novoHorario = find.widgetWithText(ChoiceChip, '16:00');
    await tester.ensureVisible(novoHorario);
    await tester.pumpAndSettle();
    await tester.tap(novoHorario);
    await tester.pump();
    expect(tester.widget<ChoiceChip>(novoHorario).selected, isTrue);
    final confirmarNovo = find.widgetWithText(
      FilledButton,
      'Confirmar novo horário',
    );
    await tester.ensureVisible(confirmarNovo);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(confirmarNovo).onPressed, isNotNull);
    await tester.tap(confirmarNovo);
    await tester.pumpAndSettle();

    final reagendado = (await repository.agendaDaRecepcao(dia))
        .singleWhere((a) => a.id == reserva.id);
    expect(reagendado.usuarioId, reserva.usuarioId);
    expect(reagendado.barbeiro.nome, 'Rafael');
    expect(reagendado.servico.nome, 'Barba');
    expect(reagendado.preco, 30);
    expect(reagendado.inicio.hour, 16);

    await tester.pumpWidget(const SizedBox.shrink());
    final doCliente = await tester.runAsync(() async {
      await repository.entrar('demo@barbearia.com', '12345678');
      return (await repository.meusAgendamentos()).singleWhere(
        (a) => a.id == reserva.id,
      );
    });
    expect(doCliente?.inicio, reagendado.inicio);
    expect(tester.takeException(), isNull);
  });
}
