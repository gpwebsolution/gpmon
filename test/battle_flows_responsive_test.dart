import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/battle/trainer_vs.dart';
import 'package:gpmon/ui/battle_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/hud.dart';
import 'package:gpmon/ui/fx/move_anims.dart';

const _sizes = <Size>[
  Size(540, 780),
  Size(393, 524),
  Size(873, 393),
];

class _ScriptedBattle extends Battle {
  _ScriptedBattle({
    required super.playerTeam,
    required super.enemyTeam,
    required super.state,
    required this.script,
  });

  final List<BattleEvent> script;

  @override
  List<BattleEvent> start() => script;
}

Future<void> _pump(
  WidgetTester tester,
  Battle battle,
  GameController ctrl,
  Size size, {
  bool animations = false,
}) async {
  Data.language = 'pt';
  ctrl.state.options['language'] = 'pt';
  ctrl.state.options['battleAnimations'] = animations;
  ctrl.state.options['textSpeed'] = 'fast';
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: Scaffold(body: BattleOverlay(ctrl: ctrl, battle: battle)),
      ),
    ),
  );
}

Future<void> _frames(WidgetTester tester, int n) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<bool> _main(WidgetTester tester) async {
  for (var i = 0; i < 1400; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (i % 8 == 0 &&
        find.byKey(const Key('battle-main-menu')).evaluate().isNotEmpty) {
      return true;
    }
  }
  return false;
}

void _inside(WidgetTester tester, Size size, String tag) {
  final r = tester.getRect(find.byKey(const Key('battle-frame')));
  expect(r.left, greaterThanOrEqualTo(-0.01), reason: tag);
  expect(r.top, greaterThanOrEqualTo(-0.01), reason: tag);
  expect(r.right, lessThanOrEqualTo(size.width + 0.01), reason: tag);
  expect(r.bottom, lessThanOrEqualTo(size.height + 0.01), reason: tag);
}

Battle _wild(GameController ctrl) {
  if (ctrl.state.team.isEmpty) {
    ctrl.state.team.add(Creature.create('bulbasaur', 8));
  }
  return Battle(
    playerTeam: ctrl.state.team,
    enemyTeam: [Creature.create('caterpie', 4)],
    state: ctrl.state,
    rng: Random(7),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await FxAtlas.load();
    await PixelFont.load();
    await MoveAnims.load();
  });

  for (final size in _sizes) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('intro e VS de treinador ($tag)', (tester) async {
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      addTearDown(tester.view.reset);
      ctrl.state.team.add(Creature.create('bulbasaur', 8));
      final battle = Battle(
        playerTeam: ctrl.state.team,
        enemyTeam: [Creature.create('caterpie', 4)],
        state: ctrl.state,
        isTrainer: true,
        trainerName: 'Líder Maré',
        trainerSprite: 'trainer_leader_rock',
        rng: Random(2),
      );
      await _pump(tester, battle, ctrl, size, animations: true);
      var sawVs = false;
      for (var i = 0; i < 900; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (find.byType(TrainerVsBar).evaluate().isNotEmpty) sawVs = true;
        expect(tester.takeException(), isNull, reason: 'intro $tag');
      }
      expect(sawVs, isTrue, reason: 'barra VS apareceu ($tag)');
      _inside(tester, size, 'VS $tag');
    });

    testWidgets('captura com esfera ($tag)', (tester) async {
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      addTearDown(tester.view.reset);
      ctrl.state.items.clear();
      ctrl.state.addItem('poke_ball', 5);
      final battle = _wild(ctrl);
      await _pump(tester, battle, ctrl, size);
      expect(await _main(tester), isTrue, reason: 'menu ($tag)');

      // LUTAR(0) -> baixo = MOCHILA(2) -> A abre a mochila -> A usa a esfera.
      ctrl.input.down(Btn.down);
      await _frames(tester, 12);
      ctrl.input.down(Btn.a);
      await _frames(tester, 24);
      ctrl.input.down(Btn.a);
      await _frames(tester, 400);
      expect(tester.takeException(), isNull, reason: 'captura $tag');
      _inside(tester, size, 'captura $tag');
    });

    testWidgets('evolução e vitória ($tag)', (tester) async {
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      addTearDown(tester.view.reset);
      final player = Creature.create('bulbasaur', 10);
      final enemy = Creature.create('caterpie', 4);
      final evolved = Creature.create('caterpie', 10);
      ctrl.state.team
        ..clear()
        ..add(player);
      final battle = _ScriptedBattle(
        playerTeam: ctrl.state.team,
        enemyTeam: [enemy],
        state: ctrl.state,
        script: [
          BattleEvent.sendOut(Side.enemy, enemy),
          BattleEvent.sendOut(Side.player, player),
          BattleEvent.evolve(evolved),
          BattleEvent.end(BattleResult.win),
        ],
      );
      await _pump(tester, battle, ctrl, size, animations: true);
      await _frames(tester, 900);
      expect(tester.takeException(), isNull, reason: 'evolução/vitória $tag');
      _inside(tester, size, 'vitória $tag');
    });
  }

  testWidgets('animações não reconstroem o overlay inteiro a cada frame',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    addTearDown(tester.view.reset);
    final player = Creature.create('bulbasaur', 10);
    final enemy = Creature.create('caterpie', 4);
    final evolved = Creature.create('caterpie', 10);
    ctrl.state.team
      ..clear()
      ..add(player);
    final battle = _ScriptedBattle(
      playerTeam: ctrl.state.team,
      enemyTeam: [enemy],
      state: ctrl.state,
      script: [
        BattleEvent.sendOut(Side.enemy, enemy),
        BattleEvent.sendOut(Side.player, player),
        BattleEvent.evolve(evolved),
        BattleEvent.end(BattleResult.win),
      ],
    );
    await _pump(tester, battle, ctrl, const Size(540, 780), animations: true);
    await _frames(tester, 5);
    final before = BattleOverlay.debugBuilds;
    await _frames(tester, 600);
    final rebuilds = BattleOverlay.debugBuilds - before;
    expect(rebuilds, lessThan(100),
        reason: 'frames não podem reconstruir o overlay inteiro ($rebuilds)');
    expect(tester.takeException(), isNull);
  });
}
