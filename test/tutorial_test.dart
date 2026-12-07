import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/tutorial.dart';
import 'package:gpmon/ui/tutorial_hint.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(Data.load);

  setUp(() => Data.language = 'pt');

  GameState introState() {
    final s = GameState.newGame();
    s.flags.add('intro');
    return s;
  }

  test('não mostra dica antes do tutorial inicial', () {
    final s = GameState.newGame();
    expect(nextTutorialHint(s, 'village'), isNull);
  });

  test('aponta o laboratório e depois a loja de Esferas', () {
    final s = introState();
    expect(nextTutorialHint(s, 'village')?.id, 'village_lab');
    s.flags.add('hint:village_lab');
    s.flags.add('starter');
    s.items['ball'] = 0;
    expect(nextTutorialHint(s, 'village')?.id, 'village_balls');
  });

  test('dicas de progresso aparecem uma vez por mapa', () {
    final s = introState()..flags.add('starter');
    expect(nextTutorialHint(s, 'route1')?.id, 'route1_grass');
    expect(nextTutorialHint(s, 'gym')?.id, 'gym_rock');
    s.flags.add('hint:route1_grass');
    expect(nextTutorialHint(s, 'route1'), isNull);
  });

  test('dica de cura exige criatura desmaiada', () {
    final s = introState();
    expect(nextTutorialHint(s, 'center'), isNull);
    s.team.add(Creature.create('brasito', 5)..hp = 0);
    expect(nextTutorialHint(s, 'center')?.id, 'center_heal');
  });

  test('controlador grava a flag e localiza a dica', () {
    final c = GameController();
    c.state = introState();
    c.onMapEntered('village');
    expect(c.hint, 'O laboratório do Professor fica à direita na vila.');
    expect(c.state.flags, contains('hint:village_lab'));

    c.clearHint();
    expect(c.hint, isNull);

    Data.language = 'en';
    c.state = introState();
    c.onMapEntered('village');
    expect(c.hint, "The Professor's lab is on the right side of the village.");
    c.dispose();
  });

  test('tutorial inicial ensina controles básicos', () async {
    final raw = await rootBundle.loadString('assets/scripts/intro_home.json');
    expect(raw, contains('D-Pad'));
    expect(raw, contains('menu'));
  });

  testWidgets('banner mostra e esconde a dica', (tester) async {
    final c = GameController();
    c.state = introState();
    c.screens.resetTo(AppScreen.overworld);
    c.onMapEntered('village');
    await tester.pumpWidget(MaterialApp(home: TutorialHintOverlay(ctrl: c)));
    expect(find.text('DICA'), findsOneWidget);
    expect(
      find.text('O laboratório do Professor fica à direita na vila.'),
      findsOneWidget,
    );
    c.clearHint();
    await tester.pump();
    expect(find.text('DICA'), findsNothing);
    c.dispose();
  });
}
