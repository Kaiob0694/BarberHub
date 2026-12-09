import 'package:barber_hub/app.dart';
import 'package:barber_hub/data/repositories/repository_provider.dart';
import 'package:barber_hub/presentation/widgets/opcao_barbeiro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('recepção cadastra cliente presencial durante o agendamento', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 950);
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
    await tester.tap(find.text('Cadastrar cliente'));
    await tester.pumpAndSettle();
    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Lia da Silva');
    await tester.enterText(campos.at(1), '(11) 98888-5555');
    await tester.tap(find.text('Salvar cliente'));
    await tester.pumpAndSettle();
    expect(find.text('Lia da Silva'), findsOneWidget);

    await tester.tap(find.byTooltip('Trocar cliente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buscar por telefone'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '11988885555');
    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();
    expect(find.text('Lia da Silva'), findsOneWidget);
    expect(find.text('(11) 98888-5555'), findsOneWidget);

    await tester.tap(find.textContaining('Corte de cabelo ·'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OpcaoBarbeiro, 'Carlos'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    final hora = find.widgetWithText(ChoiceChip, '15:30');
    await tester.ensureVisible(hora);
    await tester.tap(hora);
    await tester.pumpAndSettle();
    final confirmar = find.text('Confirmar agendamento');
    await tester.ensureVisible(confirmar);
    await tester.tap(confirmar);
    await tester.pumpAndSettle();

    final reserva = (await repository.agendaDaRecepcao(dia))
        .singleWhere((a) => a.clienteNome == 'Lia da Silva');
    expect(reserva.usuarioId, isNull);
    expect(reserva.clienteRecepcaoId, isNotNull);
    expect(reserva.clienteTelefone, '5511988885555');
    expect(reserva.barbeiro.nome, 'Carlos');

    await tester.pumpWidget(const SizedBox.shrink());
    final apareceNaAgenda = await tester.runAsync(() async {
      await repository.entrar('barbeiro@barbearia.com', '12345678');
      return (await repository.agendaDoBarbeiro(dia))
          .any((a) => a.id == reserva.id);
    });
    expect(apareceNaAgenda, isTrue);
    expect(tester.takeException(), isNull);
  });
}
