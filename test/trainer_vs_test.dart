import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/ui/battle/battle_viewport.dart';
import 'package:gpmon/ui/battle/trainer_vs.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/hud.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await FxAtlas.load();
    await PixelFont.load();
  });

  testWidgets('barra VS desenha sprite grande, painel e nome', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 160,
              height: 144,
              child: TrainerVsBar(
                name: 'Campeão Aurélio',
                sprite: 'trainer_champion',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    final sprite = tester.widget<FxSpriteView>(find.byType(FxSpriteView));
    expect(sprite.name, 'trainer_champion');
    expect(sprite.width, TrainerVsBar.spriteSize);
    expect(TrainerVsBar.spriteSize, greaterThan(56));
    expect(find.byType(HudBox), findsOneWidget);
    expect(find.byType(PixelText), findsNWidgets(3));
  });

  test('fundo e rótulo de VS seguem o tipo do treinador', () {
    expect(trainerVsBackdrop('trainer_champion'),
        'assets/images/vs_bg_champion.png');
    expect(trainerVsBackdrop('trainer_elite'), 'assets/images/vs_bg_elite.png');
    expect(trainerVsBackdrop('trainer_leader_rock'),
        'assets/images/vs_bg_leader.png');
    expect(trainerVsBackdrop('trainer_rival'), 'assets/images/vs_bg_rival.png');
    expect(trainerVsBackdrop('trainer_class_youngster'),
        'assets/images/vs_bg_default.png');
    expect(trainerVsLabel('trainer_champion'), 'CAMPEÃO');
    expect(trainerVsLabel('trainer_elite'), 'ELITE DOS QUATRO');
    expect(trainerVsLabel('trainer_leader_water'), 'LÍDER DE GINÁSIO');
    expect(trainerVsLabel('trainer_rival'), 'RIVAL');
    expect(trainerVsLabel('trainer_class_hiker'), 'TREINADOR');
  });

  testWidgets('barra VS aceita revelação zero sem estourar', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 160,
              height: 144,
              child: TrainerVsBar(
                name: 'Rival Davi',
                sprite: 'trainer_rival',
                reveal: 0,
                dx: 90,
                spriteOpacity: 0,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
