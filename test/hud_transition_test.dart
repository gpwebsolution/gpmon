import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/battle_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/hud.dart';

Battle _battle(
  GameController ctrl, {
  bool trainer = false,
  String sprite = '',
}) {
  ctrl.state.options['battleAnimations'] = true;
  ctrl.state.options['textSpeed'] = 'fast';
  ctrl.state.team.add(Creature.create('brasito', 8));
  return Battle(
    playerTeam: ctrl.state.team,
    enemyTeam: [Creature.create('folhinha', 4)],
    state: ctrl.state,
    isTrainer: trainer,
    trainerName: trainer ? 'Caio' : '',
    trainerSprite: sprite,
    rng: Random(3),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await FxAtlas.load();
    await PixelFont.load();
  });

  test('estilo da transição segue o contexto da batalha', () {
    expect(wipeStyleFor(isTrainer: false, trainerSprite: ''),
        BattleWipeStyle.wild);
    expect(wipeStyleFor(isTrainer: true, trainerSprite: 'trainer_youngster'),
        BattleWipeStyle.trainer);
    expect(wipeStyleFor(isTrainer: true, trainerSprite: 'trainer_rival'),
        BattleWipeStyle.rival);
    expect(wipeStyleFor(isTrainer: true, trainerSprite: 'trainer_leader_rock'),
        BattleWipeStyle.leader);
  });

  test('fonte bitmap carrega e mede texto', () {
    expect(PixelFont.isLoaded, isTrue);
    expect(PixelFont.textWidth('AB'), greaterThan(0));
    expect(PixelFont.textWidth('ABC'), greaterThan(PixelFont.textWidth('AB')));
  });

  testWidgets('HUD desenha caixa, barra e texto sem exceção', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 120,
            height: 60,
            child: HudBox(
              child: Column(children: [
                PixelText('BRASITO Nv8'),
                SizedBox(height: 2),
                HudBar(fraction: 0.6, width: 80, height: 6),
                HudBar(fraction: 0.3, width: 80, height: 4, exp: true),
              ]),
            ),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.takeException(), isNull);
  });

  for (final sprite in const [
    '',
    'trainer_youngster',
    'trainer_rival',
    'trainer_leader_rock',
  ]) {
    testWidgets('transição de entrada funciona para "$sprite"', (tester) async {
      final ctrl = GameController();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: BattleOverlay(
            ctrl: ctrl,
            battle: _battle(ctrl, trainer: sprite.isNotEmpty, sprite: sprite),
          ),
        ),
      ));
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
