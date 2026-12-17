import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/options.dart';
import 'package:gpmon/game/script/scripts.dart';
import 'package:gpmon/game/world_game.dart';

class _SilentBackend implements AudioBackend {
  @override
  Future<void> init({required int sfxVoices}) async {}
  @override
  Future<void> preload(Iterable<String> assets) async {}
  @override
  Future<void> playBgm(String asset,
      {String? intro, required double volume, required bool loop}) async {}
  @override
  Future<void> stopBgm() async {}
  @override
  Future<void> pauseBgm() async {}
  @override
  Future<void> resumeBgm() async {}
  @override
  Future<void> setBgmVolume(double value) async {}
  @override
  Future<void> fadeBgmTo(double value, int milliseconds) async {}
  @override
  Future<void> playSfx(int voice, String asset,
      {required double volume, required bool loop}) async {}
  @override
  Future<void> stopSfx(int voice) async {}
  @override
  Future<void> stopAllSfx() async {}
  @override
  Future<void> playJingle(String asset, {required double volume}) async {}
  @override
  Future<void> stopJingle() async {}
  @override
  Future<void> dispose() async {}
}

class _WorldSmokePainter extends CustomPainter {
  final RpgGame game;
  const _WorldSmokePainter(this.game);

  @override
  void paint(Canvas canvas, Size size) {
    final scale =
        min(size.width / screenLogicalWidth, size.height / screenLogicalHeight)
            .floor()
            .clamp(1, 100)
            .toDouble();
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    final cam = game.camera.viewfinder.position;
    canvas.translate(-cam.x, -cam.y);
    game.renderWorld(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WorldSmokePainter oldDelegate) => false;
}

Future<RpgGame> _bootAndPaint(WidgetTester tester, GameController ctrl) async {
  final game = RpgGame(ctrl);
  ctrl.game = game;
  game.overlays.addEntry('hint', (_, __) => const SizedBox.shrink());
  game.onGameResize(Vector2(160, 144));
  await tester.runAsync(game.onLoad);
  await tester.pump();

  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: CustomPaint(
          size: const Size(160, 144),
          painter: _WorldSmokePainter(game),
        ),
      ),
    ),
  );
  expect(tester.takeException(), isNull);
  return game;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.loadGen1();
    await Maps.loadGen1();
    await Scripts.loadGen1();
    await AudioService.instance.init(
      backend: _SilentBackend(),
      manifest: const AudioManifest({}),
      loadPrefs: false,
    );
  });

  test('novo jogo Gen 1 começa no quarto do Red com itens do Red', () {
    expect(Data.isGen1, isTrue);

    final state = GameState.newGen1Game();
    expect(state.mapId, 'reds_house_2f');
    expect(Maps.all.containsKey(state.mapId), isTrue);

    final map = Maps.get(state.mapId);
    expect(map.inBounds(state.x, state.y), isTrue);
    expect(map.isSolid(state.x, state.y), isFalse);

    expect(
        state.items.keys, containsAll(['potion', 'super_potion', 'poke_ball']));
    expect(state.items.keys, isNot(contains('superpotion')));
    expect(state.items.keys, isNot(contains('ball')));

    final heal = Maps.get(state.lastCenterMap);
    expect(heal.inBounds(state.lastCenterX, state.lastCenterY), isTrue);
    expect(heal.isSolid(state.lastCenterX, state.lastCenterY), isFalse);
  });

  test('GameController usa o início Gen 1 quando a fonte é Gen 1', () {
    final c = GameController()..newGame();
    addTearDown(c.dispose);
    expect(c.state.mapId, 'reds_house_2f');
    expect(Maps.get(c.state.mapId).warps.map((w) => w.toMap),
        contains('reds_house_1f'));
  });

  test('Oak no laboratório entrega o inicial escolhido', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.mapId = 'oaks_lab';
    final oak = Maps.get('oaks_lab')
        .npcs
        .firstWhere((n) => n.properties['originalSprite'] == 'SPRITE_OAK');

    c.interactNpc(oak);
    expect(c.dialog, isNotNull);
    expect(c.dialog!.choices, hasLength(Data.starters.length));

    c.closeDialog(0);

    expect(c.state.flags, contains('starter'));
    expect(c.state.flags, contains('starter:${Data.starters.first}'));
    expect(c.state.team, hasLength(1));
    expect(c.state.team.first.speciesId, Data.starters.first);
  });

  test('Oak entrega a Pokédex ao receber o Parcel do Carvalho', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'oaks_lab'
      ..flags.addAll(['starter', 'starter:${Data.starters.first}'])
      ..addItem('oaks_parcel', 1);
    final oak = Maps.get('oaks_lab')
        .npcs
        .firstWhere((n) => n.properties['originalSprite'] == 'SPRITE_OAK');

    c.interactNpc(oak);

    expect(c.state.itemCount('oaks_parcel'), 0);
    expect(c.state.itemCount('pokedex'), 1);
    expect(c.state.flags, contains('event_got_pokedex'));
    expect(c.dialog, isNotNull);
    expect(c.dialog!.pages.first, contains('PACOTE'));
  });

  testWidgets('o mundo Gen 1 carrega e desenha o quarto do Red',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    await _bootAndPaint(tester, ctrl);
  });

  testWidgets('atravessa conexão de borda e entra no tile oposto',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'pallet_town'
      ..x = 5
      ..y = 0
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);

    ctrl.input.down(Btn.up);
    game.update(0.016);
    game.syncState();

    expect(ctrl.state.mapId, 'route_1');
    expect(ctrl.state.x, 5);
    expect(ctrl.state.y, 35);
    expect(ctrl.state.dir, Dir.up.index);
  });

  testWidgets('pula barranco e cai duas casas à frente', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'route_1'
      ..x = 8
      ..y = 4
      ..dir = Dir.down.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    final map = Maps.get('route_1');
    expect(map.ledgeAt(8, 5), Dir.down);
    expect(map.isSolid(8, 5), isTrue);

    ctrl.input.down(Btn.down);
    game.update(0.016);
    ctrl.input.up(Btn.down);
    expect(ctrl.state.mapId, 'route_1');
    for (var i = 0; i < 40; i++) {
      game.update(0.016);
    }
    game.syncState();

    expect(ctrl.state.x, 8);
    expect(ctrl.state.y, 6);
    expect(ctrl.state.dir, Dir.down.index);
  });

  testWidgets('corta árvore com CORTE numa cidade real', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    final mon = Creature.create('bulbasaur', 10)
      ..moves = [MoveSlot('cut', Data.moves['cut']!.pp)];
    ctrl.state
      ..mapId = 'viridian_city'
      ..x = 13
      ..y = 4
      ..dir = Dir.right.index
      ..flags.add('intro');
    ctrl.state.team = [mon];
    ctrl.state.setBadge(1);
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());
    final map = Maps.get('viridian_city');
    expect(map.cutTreeAt(14, 4), isNotNull);
    expect(map.isSolid(14, 4), isTrue);

    // A árvore esconde o Potion oculto do Red: o primeiro A pega o item.
    game.interact();
    expect(map.cutTreeAt(14, 4), isNotNull);
    ctrl.closeDialog(0);

    game.interact();
    expect(map.cutTreeAt(14, 4), isNull);
    expect(map.isSolid(14, 4), isFalse);
  });

  testWidgets('pega item oculto uma vez e registra a flag', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'viridian_forest'
      ..x = 1
      ..y = 19
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());
    final hidden = Maps.get('viridian_forest').hiddenEventAt(1, 18)!;
    final before = ctrl.state.itemCount('potion');

    game.interact();
    expect(ctrl.state.itemCount('potion'), before + 1);
    expect(
        ctrl.state.flags, contains(hiddenItemFlag('viridian_forest', hidden)));

    ctrl.closeDialog(0);
    game.interact();
    expect(ctrl.state.itemCount('potion'), before + 1);
  });

  test('tabela da segunda trava reproduz o Red, inclusive o bug', () {
    expect(trashSecondCan(0, 0), 0);
    expect(trashSecondCan(0, 1), 0);
    expect(trashSecondCan(0, 2), 3);
    expect(trashSecondCan(0, 3), 3);
    expect(trashSecondCan(4, 1), 0);
    expect(trashSecondCan(4, 4), 7);
    expect(trashSecondCan(-1, 3), 0);
    expect(trashSecondCan(99, 3), 0);

    final flags = <String>{};
    setTrashCanTarget(flags, trashFirstPrefix, 4);
    expect(trashCanTarget(flags, trashFirstPrefix), 4);
    setTrashCanTarget(flags, trashFirstPrefix, 7);
    expect(trashCanTarget(flags, trashFirstPrefix), 7);
    expect(flags.where((f) => f.startsWith(trashFirstPrefix)).length, 1);
  });

  testWidgets('lixeira sorteada abre a primeira trava', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'vermilion_gym'
      ..x = 1
      ..y = 8
      ..dir = Dir.up.index
      ..flags.add('intro');
    setTrashCanTarget(ctrl.state.flags, trashFirstPrefix, 0);
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    game.interact();
    expect(ctrl.state.flags, contains(trashFirstOpenedFlag));
    expect(trashCanTarget(ctrl.state.flags, trashSecondPrefix), isNotNull);
    expect(ctrl.dialog!.pages.first, contains('interruptor'));
  });

  testWidgets('segunda trava abre a porta do Ginásio de Vermilion',
      (tester) async {
    final map = Maps.get('vermilion_gym');
    final door = map.door!;
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'vermilion_gym'
      ..x = 1
      ..y = 8
      ..dir = Dir.up.index
      ..flags.add('intro');
    ctrl.state.flags.add(trashFirstOpenedFlag);
    setTrashCanTarget(ctrl.state.flags, trashSecondPrefix, 0);
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    game.interact();
    expect(ctrl.state.flags, contains(trashSecondOpenedFlag));
    expect(map.ground[4 * map.width + 4], door.openGround[0]);
    expect(map.isSolid(4, 4), isFalse);
    expect(map.isSolid(5, 4), isFalse);
    map.setDoor(closed: true);
  });

  testWidgets('estátua do ginásio mostra cidade e líder', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'vermilion_gym'
      ..x = 3
      ..y = 15
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    game.interact();
    expect(ctrl.dialog!.pages.first, contains('VERMILION CITY'));
    expect(ctrl.dialog!.pages.first, contains('LT.SURGE'));
    expect(ctrl.dialog!.pages.last, contains(ctrl.state.rivalName));
    expect(ctrl.dialog!.pages.last, isNot(contains(ctrl.state.playerName)));

    ctrl.closeDialog(0);
    ctrl.state.setBadge(2);
    game.interact();
    expect(ctrl.dialog!.pages.last, contains(ctrl.state.playerName));
  });

  testWidgets('PC do Centro Pokémon oculto abre a tela do PC', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'viridian_pokecenter'
      ..x = 13
      ..y = 4
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('pc', (_, __) => const SizedBox.shrink());

    expect(Maps.get('viridian_pokecenter').hiddenEventAt(13, 3)?.function,
        'OpenPokemonCenterPC');
    game.syncState();
    game.interact();
    expect(ctrl.pcOpen, isTrue);
    expect(ctrl.screens.top, AppScreen.pc);

    ctrl.closePc();
    expect(ctrl.pcOpen, isFalse);
  });

  testWidgets('PC do quarto do Red oculto abre a tela do PC', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'reds_house_2f'
      ..x = 0
      ..y = 2
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('pc', (_, __) => const SizedBox.shrink());

    expect(
        Maps.get('reds_house_2f').hiddenEventAt(0, 1)?.function, 'OpenRedsPC');
    game.interact();
    expect(ctrl.pcOpen, isTrue);
    expect(ctrl.screens.top, AppScreen.pc);
  });

  testWidgets('moeda oculta exige COIN CASE e só pode ser pega uma vez',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'game_corner'
      ..x = 1
      ..y = 8
      ..dir = Dir.left.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());
    final hidden = Maps.get('game_corner').hiddenEventAt(0, 8)!;
    final flag = hiddenCoinFlag('game_corner', hidden);

    game.interact();
    expect(ctrl.dialog!.pages.first, contains('COIN CASE'));
    expect(ctrl.state.coins, 0);
    ctrl.closeDialog(0);

    ctrl.state.addItem('coin_case', 1);
    game.interact();
    expect(ctrl.state.coins, 10);
    expect(ctrl.state.flags, contains(flag));
    ctrl.closeDialog(0);

    game.interact();
    expect(ctrl.state.coins, 10);
    expect(ctrl.state.flags.where((f) => f == flag), hasLength(1));
  });

  testWidgets('caça-níqueis especial mostra o aviso do Red', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'game_corner'
      ..x = 17
      ..y = 10
      ..dir = Dir.right.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    game.interact();
    expect(ctrl.dialog!.pages.first, contains('Chaves'));
    expect(ctrl.state.coins, 0);
  });

  testWidgets('moeda do caça-níqueis só gira com COIN CASE e moedas',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'game_corner'
      ..x = 17
      ..y = 13
      ..dir = Dir.right.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    game.interact();
    expect(ctrl.dialog!.pages.first, contains('COIN CASE'));
    ctrl.closeDialog(0);

    ctrl.state.addItem('coin_case', 1);
    ctrl.state.addCoins(50);
    game.interact();
    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.first, isNot(contains('COIN CASE')));
    expect(ctrl.state.coins, isNot(equals(50)));
  });

  testWidgets('interruptor da Mansão alterna a passagem secreta',
      (tester) async {
    final map = Maps.get('pokemon_mansion_1f');
    final door = map.switchDoors.first;
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'pokemon_mansion_1f'
      ..x = 2
      ..y = 6
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());
    final at = door.y * map.width + door.x;
    expect(map.ground[at], door.offGround[0]);

    game.interact();
    expect(ctrl.dialog!.choices, ['SIM', 'NÃO']);
    ctrl.closeDialog(0);
    expect(ctrl.state.flags, contains(mansionSwitchFlag));
    expect(map.ground[at], door.onGround[0]);
    expect(map.collision[at], door.onCollision[0]);

    ctrl.closeDialog(0);
    game.interact();
    ctrl.closeDialog(0);
    expect(ctrl.state.flags, isNot(contains(mansionSwitchFlag)));
    expect(map.ground[at], door.offGround[0]);
  });

  testWidgets('quiz de Cinnabar abre o portão só na resposta certa',
      (tester) async {
    final map = Maps.get('cinnabar_gym');
    final gate = map.gymGates.first;
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'cinnabar_gym'
      ..x = 15
      ..y = 8
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());
    expect(map.isSolid(gate.x, gate.y), isTrue);

    game.interact();
    expect(ctrl.dialog!.choices, ['SIM', 'NÃO']);
    ctrl.closeDialog(1);
    expect(ctrl.state.flags, isNot(contains(cinnabarGateFlag(gate.index))));
    expect(map.isSolid(gate.x, gate.y), isTrue);

    ctrl.closeDialog(0);
    game.interact();
    ctrl.closeDialog(0);
    expect(ctrl.state.flags, contains(cinnabarGateFlag(gate.index)));
    expect(map.ground[gate.y * map.width + gate.x], gate.openGround[0]);
    expect(map.isSolid(gate.x, gate.y), isFalse);
  });

  testWidgets('porta do Silph Co. abre com a CARD KEY', (tester) async {
    final map = Maps.get('silph_co_2f');
    final door = map.cardKeyDoors.first;
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'silph_co_2f'
      ..x = 4
      ..y = 6
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());
    expect(map.isSolid(door.x, door.y), isTrue);

    game.interact();
    expect(ctrl.dialog!.pages.single, contains('CARTÃO-CHAVE'));
    expect(ctrl.state.flags, isNot(contains(door.flag)));
    expect(map.isSolid(door.x, door.y), isTrue);
    ctrl.closeDialog(0);

    ctrl.state.addItem('card_key', 1);
    game.interact();
    expect(ctrl.dialog!.pages.first, 'Bingo!');
    expect(ctrl.dialog!.pages.last, contains('CARTÃO-CHAVE'));
    expect(ctrl.state.flags, contains(door.flag));
    expect(map.isSolid(door.x, door.y), isFalse);
    expect(map.ground[door.y * map.width + door.x], door.openGround[0]);
  });

  testWidgets('eventos de texto restantes funcionam', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'blues_house'
      ..x = 0
      ..y = 2
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    game.interact();
    expect(ctrl.dialog!.pages.first, contains('livros'));
  });

  testWidgets('banco do Centro exige encarar a esquerda', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'viridian_pokecenter'
      ..x = 1
      ..y = 4
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    game.interact();
    expect(ctrl.dialog, isNull);
    ctrl.input.down(Btn.left);
    game.update(0.016);
    ctrl.input.up(Btn.left);
    game.interact();
    expect(ctrl.dialog!.pages.first, contains('CENTROS POKéMON'));
  });

  testWidgets('spinner do Ginásio de Viridian força o caminho', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    final map = Maps.get('viridian_gym');
    ctrl.state
      ..mapId = 'viridian_gym'
      ..x = 19
      ..y = 12
      ..dir = Dir.up.index
      ..flags.add('intro');
    for (final npc in map.npcs) {
      if (npc.role == NpcRole.trainer) {
        ctrl.state.flags.add('beat:${npc.id}');
      }
    }
    final game = await _bootAndPaint(tester, ctrl);
    expect(map.spinnerAt(19, 11), isNotNull);

    ctrl.input.down(Btn.up);
    game.update(0.016);
    ctrl.input.up(Btn.up);
    for (var i = 0; i < 400; i++) {
      game.update(0.016);
    }
    game.syncState();

    expect(ctrl.state.mapId, 'viridian_gym');
    expect(ctrl.state.x, 19);
    expect(ctrl.state.y, 2);
  });

  testWidgets('máquina de bebidas do terraço abre pelo mundo', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'celadon_mart_roof'
      ..x = 10
      ..y = 2
      ..dir = Dir.up.index
      ..money = 1000
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    game.interact();
    expect(ctrl.dialog!.choices, contains('FRESH WATER  ¥200'));
    ctrl.closeDialog(0);
    ctrl.closeDialog(0);

    expect(ctrl.state.money, 800);
    expect(ctrl.state.itemCount('fresh_water'), 1);
  });

  testWidgets('ajudante do Carvalho na Rota 2 entrega HM05 pelo mundo',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'route_2_gate'
      ..x = 2
      ..y = 4
      ..dir = Dir.left.index
      ..flags.add('intro');
    for (final id in Data.species.keys.take(10)) {
      ctrl.state.registerOwned(id);
    }
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    game.interact();
    expect(ctrl.dialog!.choices, ['SIM', 'NÃO']);
    ctrl.closeDialog(0);

    expect(ctrl.state.itemCount('hm05'), 1);
    expect(ctrl.state.flags, contains('event_got_hm05'));
  });

  testWidgets('guarda de Saffron bloqueia a passagem até receber bebida',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'route_5_gate'
      ..x = 3
      ..y = 2
      ..dir = Dir.down.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    Future<void> stepDown() async {
      ctrl.input.down(Btn.down);
      game.update(0.016);
      ctrl.input.up(Btn.down);
      for (var i = 0; i < 40; i++) {
        game.update(0.016);
      }
      game.syncState();
    }

    await stepDown();
    expect(ctrl.state.x, 3);
    expect(ctrl.state.y, 2);
    expect(ctrl.saffronGuardDrinkGiven, isFalse);
    expect(ctrl.dialog!.pages.join('\n'), contains('bloqueada'));
    ctrl.closeDialog(0);

    ctrl.state.addItem('fresh_water', 1);
    await stepDown();
    expect(ctrl.state.x, 3);
    expect(ctrl.state.y, 3);
    expect(ctrl.state.itemCount('fresh_water'), 0);
    expect(ctrl.saffronGuardDrinkGiven, isTrue);
    ctrl.closeDialog(0);

    await stepDown();
    expect(ctrl.state.y, 4);
  });

  testWidgets('portão da Rota 22 bloqueia sem a Insígnia Rocha',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'route_22_gate'
      ..x = 4
      ..y = 1
      ..dir = Dir.down.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    Future<void> stepDown() async {
      ctrl.input.down(Btn.down);
      game.update(0.016);
      ctrl.input.up(Btn.down);
      for (var i = 0; i < 40; i++) {
        game.update(0.016);
      }
      game.syncState();
    }

    await stepDown();
    expect(ctrl.state.y, 1);
    expect(ctrl.dialog!.pages.join('\n'), contains('ROCHA'));
    ctrl.closeDialog(0);

    ctrl.state.setBadge(0);
    await stepDown();
    expect(ctrl.state.y, 2);
  });

  testWidgets('Rota 23 bloqueia sem a insígnia e marca a faixa ao passar',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'route_23'
      ..x = 7
      ..y = 137
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    Future<void> stepUp() async {
      ctrl.input.down(Btn.up);
      game.update(0.016);
      ctrl.input.up(Btn.up);
      for (var i = 0; i < 40; i++) {
        game.update(0.016);
      }
      game.syncState();
    }

    await stepUp();
    expect(ctrl.state.y, 137);
    expect(ctrl.dialog!.pages.join('\n'), contains('ONDA'));
    ctrl.closeDialog(0);

    ctrl.state.setBadge(1);
    await stepUp();
    expect(ctrl.state.y, 136);
    expect(ctrl.state.flags, contains('event_passed_cascadebadge_check'));
    ctrl.closeDialog(0);
  });

  testWidgets('portão da Rota 16 bloqueia sem bicicleta', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'route_16_gate_1f'
      ..x = 3
      ..y = 8
      ..dir = Dir.right.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    Future<void> stepRight() async {
      ctrl.input.down(Btn.right);
      game.update(0.016);
      ctrl.input.up(Btn.right);
      for (var i = 0; i < 40; i++) {
        game.update(0.016);
      }
      game.syncState();
    }

    await stepRight();
    expect(ctrl.state.x, 3);
    expect(ctrl.dialog!.pages.join('\n'), contains('CICLOVIA'));
    ctrl.closeDialog(0);

    ctrl.state.addItem('bicycle', 1);
    await stepRight();
    expect(ctrl.state.x, 4);
  });

  testWidgets('mapas com encontros estáticos desenham sem quebrar',
      (tester) async {
    for (final id in ['power_plant', 'cerulean_cave_b1f']) {
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      final map = Maps.get(id);
      ctrl.state
        ..mapId = id
        ..x = map.width ~/ 2
        ..y = map.height ~/ 2
        ..flags.add('intro');
      await _bootAndPaint(tester, ctrl);
    }
  });

  test('todo NPC Gen 1 usa sprite conhecido (estático tem original)', () {
    const known = {
      'villager',
      'trainer',
      'prof',
      'nurse',
      'rival',
      'player',
      'player_f',
      'static',
    };
    for (final map in Maps.all.values) {
      for (final npc in map.npcs) {
        expect(known.contains(npc.sprite), isTrue,
            reason: '${map.id}/${npc.id}: ${npc.sprite}');
        if (npc.sprite == 'static') {
          expect(npc.properties['originalSprite'], isA<String>(),
              reason: npc.id);
        }
      }
    }
  });

  test('todo ícone Gen 1 resolvido existe (o resto cai no fallback)', () async {
    final fallback = await rootBundle.load('assets/images/items/potion.png');
    expect(fallback.lengthInBytes, greaterThan(0));

    for (final item in Data.items.values) {
      final identity = 'assets/images/items/${item.id}.png';
      if (item.iconAsset == identity) continue; // sem arte própria → fallback
      final data = await rootBundle.load(item.iconAsset);
      expect(data.lengthInBytes, greaterThan(0), reason: item.id);
    }
  });
}
