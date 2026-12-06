import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/battle/battle_viewport.dart';
import 'package:gpmon/ui/battle_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/hud.dart';
import 'package:gpmon/ui/fx/move_anims.dart';

Battle _battle(GameController ctrl) {
  ctrl.state.options['battleAnimations'] = false;
  ctrl.state.options['textSpeed'] = 'fast';
  ctrl.state.team.add(Creature.create('brasito', 8));
  return Battle(
    playerTeam: ctrl.state.team,
    enemyTeam: [Creature.create('folhinha', 4)],
    state: ctrl.state,
    isTrainer: false,
    rng: Random(7),
  );
}

void main() {
  test('battleBgAsset cobre os contextos e cai em grama', () {
    expect(battleBgAsset('grass'), 'assets/images/battle_bg_grass.png');
    expect(battleBgAsset('water'), 'assets/images/battle_bg_water.png');
    expect(battleBgAsset('cave'), 'assets/images/battle_bg_cave.png');
    expect(battleBgAsset('gym'), 'assets/images/battle_bg_gym.png');
    expect(battleBgAsset('desconhecido'), 'assets/images/battle_bg_grass.png');
  });

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await FxAtlas.load();
    await PixelFont.load();
    await MoveAnims.load();
  });

  for (final size in const [
    Size(360, 800),
    Size(800, 360),
    Size(1280, 720),
  ]) {
    testWidgets(
      'batalha imersiva sem overflow em ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final ctrl = GameController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
                body: BattleOverlay(ctrl: ctrl, battle: _battle(ctrl))),
          ),
        );
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(tester.takeException(), isNull);
        expect(find.byType(BattleViewport), findsOneWidget);
        expect(find.byType(BattleOverlay), findsOneWidget);
      },
    );
  }
}
