import 'package:abinci/models/menu_model.dart';
import 'package:abinci/widgets/menu_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

MenuModel _menu({int stock = 5, bool actif = true}) => MenuModel(
  id: 'm',
  date: DateTime(2026, 12, 14),
  service: 'midi',
  nomPlat: 'Riz sauce arachide',
  prix: 500,
  stockRestant: stock,
  actif: actif,
);

Future<void> _pump(WidgetTester tester, MenuModel m) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(body: MenuTile(menu: m)),
  ),
);

void main() {
  testWidgets('menu disponible : prix et stock affichés', (tester) async {
    await _pump(tester, _menu());
    expect(find.text('Riz sauce arachide'), findsOneWidget);
    expect(find.text('500 FCFA'), findsOneWidget);
    expect(find.text('5 disponibles'), findsOneWidget);
  });

  testWidgets('menu épuisé et menu désactivé', (tester) async {
    await _pump(tester, _menu(stock: 0));
    expect(find.text('Épuisé'), findsOneWidget);
    await _pump(tester, _menu(actif: false));
    expect(find.text('Désactivé'), findsOneWidget);
  });
}
