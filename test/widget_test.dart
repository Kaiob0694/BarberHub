import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:barber_hub/app.dart';

void main() {
  for (final largura in [320.0, 1280.0]) {
    testWidgets('login centraliza o logo em ${largura.toInt()} px', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(largura, 800);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const BarberApp());
      await tester.pumpAndSettle();

      Finder imagem(String caminho) => find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == caminho,
      );

      final logo = tester.getRect(imagem('assets/images/logo.png'));
      final foto = tester.getRect(imagem('assets/images/login_barbearia.jpg'));
      final formulario = tester.getRect(find.byType(Form));
      expect(logo.center.dx, closeTo(formulario.center.dx, 1));
      if (largura < 800) {
        expect(foto.bottom, lessThan(logo.top));
      } else {
        expect(foto.right, lessThan(formulario.left));
      }
      expect(find.text('Ainda não tem conta?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
