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
import 'package:gpmon/ui/fx/timings.dart';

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
    expect(
        wipeStyleFor(isTrainer: false, trainerSprite: '', enemyStronger: false),
        BattleWipeStyle.wild);
    expect(
        wipeStyleFor(
            isTrainer: true,
            trainerSprite: 'trainer_youngster',
            enemyStronger: false),
        BattleWipeStyle.trainer);
    expect(
        wipeStyleFor(
            isTrainer: true,
            trainerSprite: 'trainer_rival',
            enemyStronger: false),
        BattleWipeStyle.rival);
    expect(
        wipeStyleFor(
            isTrainer: true,
            trainerSprite: 'trainer_leader_rock',
            enemyStronger: false),
        BattleWipeStyle.leader);
  });

  test('matriz contexto × força da criatura inimiga', () {
    BattleWipeStyle style(bool trainer, String sprite, bool strong) =>
        wipeStyleFor(
            isTrainer: trainer, trainerSprite: sprite, enemyStronger: strong);

    expect(style(false, '', false), BattleWipeStyle.wild);
    expect(style(false, '', true), BattleWipeStyle.wildStrong);
    expect(style(true, 'trainer_youngster', false), BattleWipeStyle.trainer);
    expect(
        style(true, 'trainer_youngster', true), BattleWipeStyle.trainerStrong);
    expect(style(true, 'trainer_rival', true), BattleWipeStyle.rival);
    expect(style(true, 'trainer_leader_rock', true), BattleWipeStyle.leader);

    expect(BattleWipeStyle.wild.strong, isFalse);
    expect(BattleWipeStyle.wildStrong.strong, isTrue);
    expect(BattleWipeStyle.trainer.strong, isFalse);
    expect(BattleWipeStyle.trainerStrong.strong, isTrue);
    expect(BattleWipeStyle.rival.strong, isFalse);
    expect(BattleWipeStyle.leader.strong, isFalse);

    expect(FxTimings.introWipeStrong, greaterThan(FxTimings.introWipe));
    expect(FxTimings.introFlashStrong, greaterThan(FxTimings.introFlash));
    expect(FxTimings.introWipeFrames(true), FxTimings.introWipeStrong);
    expect(FxTimings.introWipeFrames(false), FxTimings.introWipe);
    expect(FxTimings.introFlashFrames(true), FxTimings.introFlashStrong);
    expect(FxTimings.introFlashFrames(false), FxTimings.introFlash);
  });

  test('fonte bitmap carrega e mede texto', () {
    expect(PixelFont.isLoaded, isTrue);
    expect(PixelFont.textWidth('AB'), greaterThan(0));
    expect(PixelFont.textWidth('ABC'), greaterThan(PixelFont.textWidth('AB')));
  });

  test('faixas de HP: verde >50%, amarelo >20%, vermelho no resto', () {
    expect(hpBarSpriteFor(1.0), 'hud_hp_green');
    expect(hpBarSpriteFor(0.51), 'hud_hp_green');
    expect(hpBarSpriteFor(0.5), 'hud_hp_yellow');
    expect(hpBarSpriteFor(0.21), 'hud_hp_yellow');
    expect(hpBarSpriteFor(0.2), 'hud_hp_red');
    expect(hpBarSpriteFor(0.0), 'hud_hp_red');
  });

  testWidgets('nome longo é truncado no maxWidth sem estourar', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: PixelText(
            'NOMEMUITOLONGOQUENAO CABE',
            maxWidth: 46,
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(PixelText)).width, 46);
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

  for (final trainer in const [false, true]) {
    testWidgets('transição forte (trainer=$trainer) roda sem exceções',
        (tester) async {
      final ctrl = GameController();
      ctrl.state.options['battleAnimations'] = true;
      ctrl.state.options['textSpeed'] = 'fast';
      ctrl.state.team.add(Creature.create('brasito', 3));
      final battle = Battle(
        playerTeam: ctrl.state.team,
        enemyTeam: [Creature.create('folhinha', 20)],
        state: ctrl.state,
        isTrainer: trainer,
        trainerName: trainer ? 'Caio' : '',
        trainerSprite: trainer ? 'trainer_youngster' : '',
        rng: Random(3),
      );
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: BattleOverlay(ctrl: ctrl, battle: battle),
        ),
      ));
      for (var i = 0; i < 140; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
