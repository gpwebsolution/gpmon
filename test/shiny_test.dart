import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/gb.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('variante brilhante sobrevive ao save', () {
    final c = Creature.create('brasito', 9, shiny: true);
    final loaded = Creature.fromJson(c.toJson());
    expect(loaded.shiny, isTrue);
    expect(Creature.fromJson(c.toJson()..['shiny'] = false).shiny, isFalse);
  });

  testWidgets('PixelImage só aplica a paleta alternativa quando shiny',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: PixelImage('assets/images/creatures/brasito_front.png', size: 32),
    ));
    expect(find.byType(ColorFiltered), findsNothing);

    await tester.pumpWidget(const MaterialApp(
      home: PixelImage('assets/images/creatures/brasito_front.png',
          size: 32, shiny: true),
    ));
    expect(find.byType(ColorFiltered), findsOneWidget);
  });
}
