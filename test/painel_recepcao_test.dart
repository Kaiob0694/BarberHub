import 'package:barber_hub/app.dart';
import 'package:barber_hub/data/repositories/repository_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('recepção consulta a agenda e cadastra a folga de um barbeiro', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(() {
      tester.view.reset();
      repository.sair();
    });

    await tester.runAsync(
      () => repository.entrar('recepcao@barbearia.com', '12345678'),
    );
    await tester.pumpWidget(const BarberApp());
    await tester.pumpAndSettle();

    expect(find.text('Agenda da equipe'), findsOneWidget);
    expect(find.text('Barbearia Navalha de Ouro'), findsOneWidget);
    await tester.tap(find.byTooltip('Próximo dia'));
    await tester.pumpAndSettle();
    expect(find.text('João (exemplo)'), findsOneWidget);

    final editar = find.byTooltip('Editar expediente de Rafael');
    await tester.ensureVisible(editar);
    await tester.tap(editar);
    await tester.pumpAndSettle();
    expect(find.text('Expediente de Rafael'), findsOneWidget);

    final segunda = find.widgetWithText(SwitchListTile, 'Segunda');
    expect(tester.widget<SwitchListTile>(segunda).value, isTrue);
    await tester.tap(segunda);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(segunda).value, isFalse);

    await tester.tap(find.text('Salvar horário'));
    await tester.pumpAndSettle();
    expect(find.text('Expediente de Rafael atualizado.'), findsOneWidget);
    final expediente = (await repository.expedientesDosBarbeiros([2]))[2]!;
    expect(expediente.containsKey(DateTime.monday), isFalse);
    expect(expediente.containsKey(DateTime.tuesday), isTrue);

    final unidade = await repository.barbeariaDaRecepcao();
    final barbeiro = unidade.barbeiros.singleWhere((b) => b.id == 2);
    final agora = DateTime.now();
    final proximaSegunda = DateTime(
      agora.year,
      agora.month,
      agora.day + 8 - agora.weekday,
    );
    final horarios = repository.horariosDisponiveis(
      barbearia: unidade,
      barbeiro: barbeiro,
      servico: unidade.servicos.first,
      data: proximaSegunda,
    );
    await tester.pump(const Duration(milliseconds: 160));
    expect(await horarios, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
