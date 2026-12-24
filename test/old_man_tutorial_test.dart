import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/battle_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/move_anims.dart';
import 'package:gpmon/ui/fx/red_font.dart';

Battle _oldManBattle() {
  final state = GameState.newGame();
  state.team.add(Creature.create('bulbasaur', 8));
  return Battle(
    playerTeam: state.team,
    enemyTeam: [Creature.create('weedle', 5)],
    state: state,
    isOldManTutorial: true,
    rng: Random(7),
  );
}

GameController _controller() {
  final c = GameController();
  addTearDown(c.dispose);
  c.state
    ..mapId = 'viridian_city'
    ..flags.add('event_got_pokedex')
    ..options['battleAnimations'] = false
    ..options['textSpeed'] = 'fast';
  c.state.team.add(Creature.create('bulbasaur', 8, rng: Random(1)));
  return c;
}

NpcDef _oldMan() => Maps.get('viridian_city').npcs.singleWhere(
      (n) => n.properties['textId'] == 'TEXT_VIRIDIANCITY_OLD_MAN',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await FxAtlas.load();
    await RedFont.load();
    await MoveAnims.load();
  });

  test('demo do Velho não envia o POKéMON do jogador', () {
    final b = _oldManBattle();
    expect(b.isOldManTutorial, isTrue);
    final ev = b.start();
    final sends = ev.where((e) => e.kind == EvKind.sendOut).toList();
    expect(sends, hasLength(1));
    expect(sends.single.side, Side.enemy);
    expect(sends.single.species, 'weedle');
    expect(sends.single.level, 5);
    expect(
      ev.any((e) => e.kind == EvKind.msg && e.text.contains('Vai,')),
      isFalse,
    );
    expect(
      ev.any((e) => e.kind == EvKind.msg && e.text.contains('apareceu')),
      isTrue,
    );
  });

  test('POKé BOLA do Velho captura com 3 balanços sem gastar item', () {
    final b = _oldManBattle();
    b.state.items['poke_ball'] = 2;
    final teamBefore = List.of(b.state.team);
    final ev = b.useOldManBall();

    expect(
      ev.any((e) =>
          e.kind == EvKind.msg && e.text.contains('OLD MAN usou POKé BOLA!')),
      isTrue,
    );
    expect(ev.any((e) => e.kind == EvKind.ballThrow), isTrue);
    final shake = ev.singleWhere((e) => e.kind == EvKind.shake);
    expect(shake.value, 3);
    expect(shake.ok, isTrue);
    expect(ev.any((e) => e.kind == EvKind.caught), isTrue);
    final end = ev.last;
    expect(end.kind, EvKind.end);
    expect(end.result, BattleResult.caught);
    expect(b.over, isTrue);
    expect(b.captured, isNull);
    expect(b.state.itemCount('poke_ball'), 2);
    expect(b.state.team, teamBefore);
    expect(b.state.dexCaught, isNot(contains('weedle')));
  });

  test('Velho pergunta se está com pressa: SIM recusa, NÃO explica', () {
    final c = _controller();

    c.interactNpc(_oldMan());
    expect(c.dialog!.choices, hasLength(2));
    expect(c.dialog!.pages.join('\n'), contains('pressa'));
    c.closeDialog(0);
    expect(c.dialog!.pages.join('\n'), contains('tempo é dinheiro'));
    expect(c.battle, isNull);

    c.closeDialog(0);
    c.interactNpc(_oldMan());
    c.closeDialog(1);
    expect(c.dialog!.pages.join('\n'), contains('POKéDEX'));
    expect(c.dialog!.pages.join('\n'), contains('como faz'));
    expect(c.battle, isNull);

    c.closeDialog(0);
    expect(c.battle, isNotNull);
    expect(c.battle!.isOldManTutorial, isTrue);
    expect(c.battle!.isTrainer, isFalse);
    expect(c.battle!.enemy.speciesId, 'weedle');
    expect(c.battle!.enemy.level, 5);
    expect(c.state.dexSeen, contains('weedle'));
  });

  test('pós-demo mostra dica sem capturar Weedle nem gastar esfera', () {
    final c = _controller();
    c.state.items['poke_ball'] = 1;

    c.interactNpc(_oldMan());
    c.closeDialog(1);
    c.closeDialog(0);
    expect(c.battle, isNotNull);
    c.finishBattle(BattleResult.caught);

    expect(c.dialog!.pages.join('\n'), contains('enfraquecer'));
    expect(c.state.team, hasLength(1));
    expect(c.state.team.single.speciesId, 'bulbasaur');
    expect(c.state.dexSeen, contains('weedle'));
    expect(c.state.dexCaught, isNot(contains('weedle')));
    expect(c.state.itemCount('poke_ball'), 1);
  });

  testWidgets('UI automatiza LUTAR→MOCHILA→POKé BOLA x50 sem HUD do jogador',
      (tester) async {
    final c = _controller();
    c.interactNpc(_oldMan());
    c.closeDialog(1);
    c.closeDialog(0);
    final b = c.battle!;

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: BattleOverlay(ctrl: c, battle: b)),
      ),
    );

    var sawMain = false;
    var sawBag = false;
    var sawOldBack = false;
    var sawPlayerHud = false;
    var sawEnemyHud = false;
    var finished = false;
    for (var i = 0; i < 1800; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final texts = tester
          .widgetList<RedText>(find.byType(RedText))
          .map((t) => t.text)
          .toSet();
      if (texts.contains(Data.string('battle_fight', 'LUTAR')) &&
          texts.contains(Data.string('battle_bag_menu', 'MOCHILA'))) {
        sawMain = true;
      }
      if (texts.contains('POKÉ BOLA x50')) sawBag = true;
      if (find.byKey(const Key('battle-old-man-back')).evaluate().isNotEmpty) {
        sawOldBack = true;
      }
      if (find.byKey(const Key('battle-player-info')).evaluate().isNotEmpty) {
        sawPlayerHud = true;
      }
      if (find.byKey(const Key('battle-enemy-info')).evaluate().isNotEmpty) {
        sawEnemyHud = true;
      }
      if (c.battle == null && c.dialog != null) {
        finished = true;
        break;
      }
    }

    expect(tester.takeException(), isNull);
    expect(sawMain, isTrue);
    expect(sawBag, isTrue);
    expect(sawOldBack, isTrue);
    expect(sawPlayerHud, isFalse);
    expect(sawEnemyHud, isFalse);
    expect(finished, isTrue);
    expect(c.dialog!.pages.join('\n'), contains('enfraquecer'));
    expect(c.state.team, hasLength(1));
    expect(c.state.dexCaught, isNot(contains('weedle')));
    expect(c.state.itemCount('poke_ball'), 5);
  });
}
