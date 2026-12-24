import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/encounter_transition.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/battle_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/hud.dart';
import 'package:gpmon/ui/fx/red_font.dart';
import 'package:gpmon/ui/fx/timings.dart';

Battle _battle(
  GameController ctrl, {
  bool trainer = false,
  String sprite = '',
}) {
  ctrl.state.options['battleAnimations'] = true;
  ctrl.state.options['textSpeed'] = 'fast';
  ctrl.state.team.add(Creature.create('bulbasaur', 8));
  return Battle(
    playerTeam: ctrl.state.team,
    enemyTeam: [Creature.create('caterpie', 4)],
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
    await RedFont.load();
  });

  test('transição segue os 3 bits do Red (treinador, força, masmorra)', () {
    BattleWipeStyle style(bool trainer, bool strong, bool dungeon) =>
        wipeStyleFor(
            isTrainer: trainer, enemyStronger: strong, dungeon: dungeon);

    expect(style(false, false, false), BattleWipeStyle.doubleCircle);
    expect(style(true, false, false), BattleWipeStyle.spiralInward);
    expect(style(false, true, false), BattleWipeStyle.circle);
    expect(style(true, true, false), BattleWipeStyle.spiralOutward);
    expect(style(false, false, true), BattleWipeStyle.horizontalStripes);
    expect(style(true, false, true), BattleWipeStyle.shrink);
    expect(style(false, true, true), BattleWipeStyle.verticalStripes);
    expect(style(true, true, true), BattleWipeStyle.split);
  });

  test('bits são independentes e a tabela tem 8 estilos', () {
    expect(BattleWipeStyle.values.length, 8);
    // Sprite/classe antigos não mudam a escolha (o Red só olha os 3 bits).
    expect(
        wipeStyleFor(
            isTrainer: true,
            trainerSprite: 'trainer_rival',
            trainerClass: 'rival1',
            enemyStronger: false),
        BattleWipeStyle.spiralInward);
    expect(
        wipeStyleFor(
            isTrainer: true,
            trainerSprite: 'sprite_super_nerd',
            trainerClass: 'brock',
            enemyStronger: true,
            dungeon: true),
        BattleWipeStyle.split);

    expect(FxTimings.introWipeStrong, greaterThan(FxTimings.introWipe));
    expect(FxTimings.introFlashStrong, greaterThan(FxTimings.introFlash));
    expect(FxTimings.introWipeFrames(true), FxTimings.introWipeStrong);
    expect(FxTimings.introWipeFrames(false), FxTimings.introWipe);
    expect(FxTimings.introFlashFrames(true), FxTimings.introFlashStrong);
    expect(FxTimings.introFlashFrames(false), FxTimings.introFlash);
  });

  test('mapas de masmorra do Red', () {
    expect(isDungeonMap('viridian_forest'), isTrue);
    expect(isDungeonMap('mt_moon_b2f'), isTrue);
    expect(isDungeonMap('ss_anne_captains_room'), isTrue);
    expect(isDungeonMap('silph_co_8f'), isTrue);
    expect(isDungeonMap('cerulean_cave_1f'), isTrue);
    // Buracos documentados no Red: não entram.
    expect(isDungeonMap('victory_road_2f'), isFalse);
    expect(isDungeonMap('seafoam_islands_b1f'), isFalse);
    expect(isDungeonMap('silph_co_9f'), isFalse);
    expect(isDungeonMap('pokemon_mansion_1f'), isFalse);
    expect(isDungeonMap('route_1'), isFalse);
  });

  test('fonte bitmap carrega e mede texto', () {
    expect(RedFont.isLoaded, isTrue);
    expect(RedFont.textWidth('AB'), greaterThan(0));
    expect(RedFont.textWidth('ABC'), greaterThan(RedFont.textWidth('AB')));
  });

  test('faixas de HP: verde >50%, amarelo >20%, vermelho no resto', () {
    expect(hpBarSpriteFor(1.0), 'hud_hp_green');
    expect(hpBarSpriteFor(0.51), 'hud_hp_green');
    expect(hpBarSpriteFor(0.5), 'hud_hp_yellow');
    expect(hpBarSpriteFor(0.21), 'hud_hp_yellow');
    expect(hpBarSpriteFor(0.2), 'hud_hp_red');
    expect(hpBarSpriteFor(0.0), 'hud_hp_red');
  });

  testWidgets('nome longo respeita maxWidth sem estourar', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: RedText(
            'NOMEMUITOLONGOQUENAO CABE',
            maxWidth: 46,
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(RedText)).width, 46);
  });

  testWidgets('HUD desenha caixa, barra e texto sem exceção', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 120,
            height: 60,
            child: HudBox(
              child: Column(children: [
                RedText('BRASITO Nv8'),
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
        debugShowCheckedModeBanner: false,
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
      ctrl.state.team.add(Creature.create('bulbasaur', 3));
      final battle = Battle(
        playerTeam: ctrl.state.team,
        enemyTeam: [Creature.create('caterpie', 20)],
        state: ctrl.state,
        isTrainer: trainer,
        trainerName: trainer ? 'Caio' : '',
        trainerSprite: trainer ? 'trainer_youngster' : '',
        rng: Random(3),
      );
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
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
