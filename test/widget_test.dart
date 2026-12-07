import 'package:flutter_test/flutter_test.dart';

import 'package:barber_hub/app.dart';

void main() {
  testWidgets('abre na tela de login', (tester) async {
    await tester.pumpWidget(const BarberApp());

    expect(find.text('Ainda não tem conta?'), findsOneWidget);
  });
}
