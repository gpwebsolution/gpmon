import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/battle.dart';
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
  game.overlays.addEntry('slots', (_, __) => const SizedBox.shrink());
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
    await Data.load();
    await Maps.load();
    await Scripts.load();
    await AudioService.instance.init(
      backend: _SilentBackend(),
      manifest: const AudioManifest({}),
      loadPrefs: false,
    );
  });

  test('novo jogo Gen 1 começa no quarto do Red com itens do Red', () {
    expect(Data.isLoaded, isTrue);

    final state = GameState.newGame();
    expect(state.mapId, 'reds_house_2f');
    expect(Maps.all.containsKey(state.mapId), isTrue);

    final map = Maps.get(state.mapId);
    expect(map.inBounds(state.x, state.y), isTrue);
    expect(map.isSolid(state.x, state.y), isFalse);

    expect(
        state.items.keys, containsAll(['potion', 'super_potion', 'poke_ball']));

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

  testWidgets('Oak no laboratório não oferece menu de lista de iniciais',
      (tester) async {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.mapId = 'oaks_lab';
    final oak = Maps.get('oaks_lab')
        .npcs
        .firstWhere((n) => n.properties['originalSprite'] == 'SPRITE_OAK');

    c.interactNpc(oak);
    await tester.pump();
    expect(c.dialog, isNotNull);
    expect(c.dialog!.choices, isEmpty);
    expect(c.dialog!.pages.join('\n'), contains('POKéMON'));
    expect(c.state.team, isEmpty);
  });

  testWidgets('Oak entrega a Pokédex ao receber o Parcel do Carvalho',
      (tester) async {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'oaks_lab'
      ..flags.addAll([
        'starter',
        'starter:${Data.starters.first}',
        'event_battled_rival_in_oaks_lab',
      ])
      ..addItem('oaks_parcel', 1);
    final oak = Maps.get('oaks_lab')
        .npcs
        .firstWhere((n) => n.properties['originalSprite'] == 'SPRITE_OAK');
    final pages = <String>[];

    c.interactNpc(oak);
    for (var i = 0; i < 100 && (c.dialog != null || c.scriptRunning); i++) {
      await tester.pump();
      final dialog = c.dialog;
      if (dialog == null) continue;
      pages.addAll(dialog.pages);
      c.closeDialog(0);
      await tester.pump();
    }

    expect(c.scriptRunning, isFalse);
    expect(c.state.itemCount('oaks_parcel'), 0);
    expect(c.state.itemCount('pokedex'), 1);
    expect(
      c.state.flags,
      containsAll([
        'event_got_pokedex',
        'event_oak_got_parcel',
        'event_1st_route22_rival_battle',
        'event_route22_rival_wants_battle',
      ]),
    );
    expect(pages.join('\n'), contains('PACOTE DO'));
    expect(pages.join('\n'), contains('Vovô'));
    expect(pages.join('\n'), contains('POKéDEX do PROF.'));
  });

  test('Pacote do Carvalho alterna rival, Pokédex e Velho de Viridian', () {
    final lab = Maps.get('oaks_lab');
    final rival = lab.npcs
        .firstWhere((n) => n.properties['textId'] == 'TEXT_OAKSLAB_RIVAL');
    final pokedex1 = lab.npcs
        .firstWhere((n) => n.properties['textId'] == 'TEXT_OAKSLAB_POKEDEX1');
    final viridian = Maps.get('viridian_city');
    final oldMan = viridian.npcs.firstWhere(
        (n) => n.properties['textId'] == 'TEXT_VIRIDIANCITY_OLD_MAN');
    final sleepy = viridian.npcs.firstWhere(
        (n) => n.properties['textId'] == 'TEXT_VIRIDIANCITY_OLD_MAN_SLEEPY');

    expect(npcHiddenByStory(rival, {}), isFalse);
    expect(
      npcHiddenByStory(rival, {'event_battled_rival_in_oaks_lab'}),
      isTrue,
    );
    expect(
      npcHiddenByStory(rival, {
        'event_battled_rival_in_oaks_lab',
        'event_oak_rival_cutscene',
      }),
      isFalse,
    );
    expect(
      npcHiddenByStory(rival, {
        'event_battled_rival_in_oaks_lab',
        'event_got_pokedex',
      }),
      isTrue,
    );

    expect(npcHiddenByStory(pokedex1, {}), isFalse);
    expect(npcHiddenByStory(pokedex1, {'event_got_pokedex'}), isTrue);

    expect(npcHiddenByStory(oldMan, {}), isTrue);
    expect(npcHiddenByStory(sleepy, {}), isFalse);
    expect(npcHiddenByStory(oldMan, {'event_got_pokedex'}), isFalse);
    expect(npcHiddenByStory(sleepy, {'event_got_pokedex'}), isTrue);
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
    expect(ctrl.dialog, isNull);
    expect(ctrl.slotsOpen, isTrue);
    expect(ctrl.state.coins, 50);
    ctrl.closeSlots();
    expect(ctrl.slotsOpen, isFalse);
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

  testWidgets('PC do Bill executa o separador de células', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'bills_house'
      ..x = 1
      ..y = 5
      ..dir = Dir.up.index
      ..flags.addAll(['intro', 'event_bill_said_use_cell_separator']);
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    game.interact();
    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.single, contains('Separador de'));
    expect(
        ctrl.state.flags, isNot(contains('event_used_cell_separator_on_bill')));

    ctrl.closeDialog(0);
    expect(
        ctrl.state.flags,
        containsAll([
          'event_used_cell_separator_on_bill',
          'event_met_bill_2',
          'event_met_bill',
        ]));

    game.interact();
    expect(ctrl.pcOpen, isFalse);
    expect(ctrl.dialog!.pages.single, contains('TELEPORTER'));
    ctrl.closeDialog(0);
  });

  test('entrar na Rota 25 após o bilhete libera a coleção de Bill', () {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state.flags.addAll([
      'intro',
      'event_bill_said_use_cell_separator',
      'event_used_cell_separator_on_bill',
      'event_met_bill_2',
      'event_met_bill',
      'event_got_ss_ticket',
    ]);
    ctrl.onMapEntered('route_25');
    expect(ctrl.state.flags, contains('event_left_bills_house_after_helping'));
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
        ctrl.state.flags.add('beat:${npc.trainerId ?? npc.id}');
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

  testWidgets('velho dormindo bloqueia o norte de Viridian antes da Pokédex',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'viridian_city'
      ..x = 19
      ..y = 10
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    ctrl.input.down(Btn.up);
    game.update(1 / 60);
    ctrl.input.up(Btn.up);
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
    }
    game.syncState();

    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.join('\n'), contains('propriedade'));
    expect(ctrl.state.x, 19);
    expect(ctrl.state.y, 10);
    expect(ctrl.state.dir, Dir.down.index);

    ctrl.closeDialog(0);
    ctrl.state.flags.add('event_got_pokedex');
    ctrl.input.down(Btn.up);
    game.update(1 / 60);
    ctrl.input.up(Btn.up);
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
      game.syncState();
      if (ctrl.state.y == 9) break;
    }
    expect(ctrl.dialog, isNull);
    expect(ctrl.state.x, 19);
    expect(ctrl.state.y, 9);
  });

  testWidgets('saída leste de Pewter bloqueia antes de Brock', (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'pewter_city'
      ..x = 34
      ..y = 17
      ..dir = Dir.right.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    ctrl.input.down(Btn.right);
    game.update(1 / 60);
    ctrl.input.up(Btn.right);
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
    }
    game.syncState();

    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.join('\n'), contains('BROCK'));
    expect(ctrl.state.x, 34);
    expect(ctrl.state.y, 17);
    expect(ctrl.state.dir, Dir.left.index);

    ctrl.closeDialog(0);
    ctrl.state.setBadge(0);
    ctrl.input.down(Btn.right);
    game.update(1 / 60);
    ctrl.input.up(Btn.right);
    for (var i = 0; i < 40; i++) {
      game.update(1 / 60);
      game.syncState();
      if (ctrl.state.x == 35) break;
    }
    expect(ctrl.dialog, isNull);
    expect(ctrl.state.x, 35);
    expect(ctrl.state.y, 17);
  });

  testWidgets('Ginásio de Viridian tranca sem as sete primeiras insígnias',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'viridian_city'
      ..x = 31
      ..y = 8
      ..dir = Dir.right.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    ctrl.input.down(Btn.right);
    game.update(1 / 60);
    ctrl.input.up(Btn.right);
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
    }
    game.syncState();

    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.join('\n'), contains('trancadas'));
    expect(ctrl.state.x, 31);
    expect(ctrl.state.y, 8);
    expect(ctrl.state.dir, Dir.down.index);

    ctrl.closeDialog(0);
    for (var i = 0; i < 7; i++) {
      ctrl.state.setBadge(i);
    }
    ctrl.input.down(Btn.right);
    game.update(1 / 60);
    ctrl.input.up(Btn.right);
    for (var i = 0; i < 40; i++) {
      game.update(1 / 60);
      game.syncState();
      if (ctrl.state.x == 32) break;
    }
    expect(ctrl.dialog, isNull);
    expect(ctrl.state.mapId, 'viridian_city');
    expect(ctrl.state.x, 32);
    expect(ctrl.state.y, 8);

    ctrl.input.down(Btn.up);
    game.update(1 / 60);
    ctrl.input.up(Btn.up);
    for (var i = 0; i < 300; i++) {
      game.update(1 / 60);
      game.syncState();
      if (ctrl.state.mapId == 'viridian_gym') break;
    }
    expect(ctrl.state.mapId, 'viridian_gym');
  });

  testWidgets('Museu de Pewter cobra o ingresso ao pisar em (9,4)',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'museum_1f'
      ..x = 9
      ..y = 5
      ..dir = Dir.up.index
      ..money = 100
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    ctrl.input.down(Btn.up);
    game.update(1 / 60);
    ctrl.input.up(Btn.up);
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
    }
    game.syncState();

    expect(ctrl.state.x, 9);
    expect(ctrl.state.y, 4);
    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.join('\n'), contains('¥50'));

    ctrl.closeDialog(1);
    expect(ctrl.dialog!.pages.join('\n'), contains('Volte sempre'));
    ctrl.closeDialog(0);
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
    }
    game.syncState();
    expect(ctrl.state.y, 5);
    expect(ctrl.state.money, 100);
    expect(ctrl.state.flags, isNot(contains('event_bought_museum_ticket')));

    ctrl.input.down(Btn.up);
    game.update(1 / 60);
    ctrl.input.up(Btn.up);
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
    }
    ctrl.closeDialog(0);
    expect(ctrl.state.money, 50);
    expect(ctrl.state.flags, contains('event_bought_museum_ticket'));
    expect(ctrl.dialog!.pages.join('\n'), contains('Obrigado'));
    ctrl.closeDialog(0);

    ctrl.input.down(Btn.up);
    game.update(1 / 60);
    ctrl.input.up(Btn.up);
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
      game.syncState();
      if (ctrl.state.y == 3) break;
    }
    expect(ctrl.state.y, 3);
    expect(ctrl.dialog, isNull);
  });

  testWidgets('marinheiro do S.S. Anne empurra sem bilhete e libera com ele',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'vermilion_city'
      ..x = 18
      ..y = 29
      ..dir = Dir.down.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    ctrl.input.down(Btn.down);
    game.update(1 / 60);
    ctrl.input.up(Btn.down);
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
    }
    game.syncState();

    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.join('\n'), contains('bilhete'));
    expect(ctrl.dialog!.pages.join('\n'), contains('precisa'));
    expect(ctrl.state.x, 18);
    expect(ctrl.state.y, 30);
    ctrl.closeDialog(0);
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
    }
    game.syncState();
    expect(ctrl.state.x, 18);
    expect(ctrl.state.y, 29);

    ctrl.state.addItem('s_s_ticket', 1);
    ctrl.input.down(Btn.down);
    game.update(1 / 60);
    ctrl.input.up(Btn.down);
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
    }
    game.syncState();
    expect(ctrl.dialog!.pages.join('\n'), contains('BILHETE S.S.'));
    ctrl.closeDialog(0);

    ctrl.input.down(Btn.down);
    game.update(1 / 60);
    ctrl.input.up(Btn.down);
    for (var i = 0; i < 300; i++) {
      game.update(1 / 60);
      game.syncState();
      if (ctrl.state.mapId == 'vermilion_dock') break;
    }
    expect(ctrl.state.mapId, 'vermilion_dock');
    expect(ctrl.state.x, 14);
    expect(ctrl.state.y, 0);
  });

  testWidgets('S.S. Anne parte ao sair do cais com a MO01 e fecha o embarque',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'vermilion_dock'
      ..x = 14
      ..y = 1
      ..dir = Dir.up.index
      ..flags.addAll(['intro', 'event_got_hm01']);
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    ctrl.input.down(Btn.up);
    game.update(1 / 60);
    ctrl.input.up(Btn.up);
    for (var i = 0; i < 300; i++) {
      game.update(1 / 60);
      game.syncState();
      if (ctrl.state.mapId == 'vermilion_city') break;
    }
    expect(ctrl.state.mapId, 'vermilion_city');
    expect(ctrl.state.flags, contains('event_ss_anne_left'));
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
    }

    game.debugLoadMap('vermilion_dock', 14, 1, Dir.down);
    ctrl.input.down(Btn.down);
    game.update(1 / 60);
    ctrl.input.up(Btn.down);
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
    }
    game.syncState();
    expect(ctrl.state.mapId, 'vermilion_dock');
    expect(ctrl.state.x, 14);
    expect(ctrl.state.y, 1);
    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.join('\n'), contains('partiu'));
  });

  testWidgets('resgate do Sr. Fuji leva da torre para a casa dele',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'pokemon_tower_7f'
      ..x = 10
      ..y = 4
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());

    game.interact();
    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.join('\n'), contains('Venha comigo'));
    ctrl.closeDialog(0);
    await tester.pump();

    for (var i = 0; i < 300; i++) {
      game.update(1 / 60);
      game.syncState();
      if (ctrl.state.mapId == 'mr_fujis_house') break;
    }
    expect(ctrl.state.mapId, 'mr_fujis_house');
    expect(ctrl.state.x, 3);
    expect(ctrl.state.y, 7);
    expect(ctrl.state.dir, Dir.up.index);
    expect(
      ctrl.state.flags,
      containsAll(['event_rescued_mr_fuji', 'event_rescued_mr_fuji_2']),
    );

    for (var i = 0; i < 60; i++) {
      game.update(1 / 60);
      game.syncState();
    }
    game.debugPlace(3, 2, Dir.up);
    game.interact();
    expect(ctrl.dialog!.pages.join('\n'), contains('SR.FUJI'));
    ctrl.closeDialog(0);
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

  testWidgets('Dojô de Luta: Mestre em (4,3) desafia e libera os Hitmon',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.giveCreature('pikachu', 50);
    ctrl.state
      ..mapId = 'fighting_dojo'
      ..x = 4
      ..y = 4
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());
    game.overlays.addEntry('battle', (_, __) => const SizedBox.shrink());

    ctrl.input.down(Btn.up);
    game.update(0.016);
    ctrl.input.up(Btn.up);
    for (var i = 0; i < 40; i++) {
      game.update(0.016);
    }
    game.syncState();

    expect(ctrl.state.x, 4);
    expect(ctrl.state.y, 3);
    expect(ctrl.state.dir, Dir.right.index);
    expect(ctrl.dialog!.pages.join('\n'), contains('KARATÊ'));

    final texts = <String>[];
    var battleSeen = false;
    for (var step = 0; step < 240; step++) {
      await tester.pump(const Duration(milliseconds: 60));
      game.update(0.06);
      if (ctrl.dialog != null) {
        texts.addAll(ctrl.dialog!.pages);
        ctrl.closeDialog(0);
        await tester.pump();
        continue;
      }
      if (ctrl.battle != null) {
        battleSeen = true;
        expect(ctrl.battle!.enemyTeam, isNotEmpty);
        ctrl.finishBattle(BattleResult.win);
        await tester.pump();
        continue;
      }
      if (!ctrl.scriptRunning) break;
    }

    expect(battleSeen, isTrue);
    expect(ctrl.scriptRunning, isFalse);
    expect(texts.join('\n'), contains('Derrotado'));
    expect(texts.join('\n'), contains('Escolha o que'));
    expect(
        ctrl.state.flags,
        containsAll([
          'event_beat_karate_master',
          'beat:trainer_fighting_dojo_5_3',
          'event_beat_fighting_dojo_trainer_0',
          'event_beat_fighting_dojo_trainer_3',
        ]));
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

  testWidgets('fala com o atendente por cima do balcão da loja',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'pewter_mart'
      ..x = 2
      ..y = 5
      ..dir = Dir.left.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());
    game.overlays.addEntry('shop', (_, __) => const SizedBox.shrink());
    expect(Maps.get('pewter_mart').isSolid(1, 5), isTrue);

    game.interact();

    expect(ctrl.activeShop?.id, 'pewter_mart_clerk');
  });

  testWidgets('enfermeira do Centro dispara a animação da máquina',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.giveCreature('pikachu', 10);
    ctrl.state.team.first.hp = 1;
    ctrl.state
      ..mapId = 'pewter_pokecenter'
      ..x = 3
      ..y = 3
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());
    expect(Maps.get('pewter_pokecenter').isSolid(3, 2), isTrue);

    game.interact();
    expect(ctrl.dialog, isNotNull);
    ctrl.closeDialog(0);

    expect(ctrl.state.team.first.hp, ctrl.state.team.first.maxHp);
    expect(game.healing, isTrue);
    expect(game.healMachine, (1, 0));
    expect(ctrl.dialogLocked, isTrue);

    for (var i = 0; i < 80; i++) {
      game.update(0.016);
    }
    expect(game.healing, isFalse);
    expect(ctrl.dialogLocked, isFalse);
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
      'poke_ball',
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

  testWidgets('mundo congela durante diálogo e retoma ao fechar',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'pallet_town'
      ..x = 5
      ..y = 6
      ..dir = Dir.right.index
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, ctrl);
    game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());
    ctrl.input.down(Btn.right);
    game.update(0.016);
    ctrl.input.up(Btn.right);
    expect(ctrl.state.x, 5);

    ctrl.showDialog(const ['Parado']);
    for (var i = 0; i < 30; i++) {
      game.update(0.016);
    }
    game.syncState();
    expect(ctrl.state.x, 5, reason: 'diálogo congela o passo do jogador');

    ctrl.closeDialog(0);
    for (var i = 0; i < 30; i++) {
      game.update(0.016);
    }
    game.syncState();
    expect(ctrl.state.x, 6, reason: 'passo retoma depois do diálogo');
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
