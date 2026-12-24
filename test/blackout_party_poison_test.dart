import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/blackout_service.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/party_rules.dart';
import 'package:gpmon/game/pc_logic.dart';
import 'package:gpmon/game/poison_service.dart';

class _Silent implements AudioBackend {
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

Creature _mon(String id, int level) =>
    Creature.create(id, level, rng: Random(1));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await AudioService.instance.init(
      backend: _Silent(),
      manifest: const AudioManifest({}),
      loadPrefs: false,
    );
  });

  test('PartyRules exige ao menos uma criatura apta', () {
    final empty = GameState.newGame();
    expect(PartyRules.canBattle(empty), isFalse);

    final fainted = GameState.newGame()..team.add(_mon('bulbasaur', 5)..hp = 0);
    expect(PartyRules.canBattle(fainted), isFalse);

    fainted.team.add(_mon('squirtle', 5));
    expect(PartyRules.canBattle(fainted), isTrue);
  });

  test('PC não deixa depositar se o time ficar sem alguém apto', () {
    final s = GameState.newGame();
    s.team.add(_mon('bulbasaur', 5)..hp = 0);
    s.team.add(_mon('squirtle', 5)..hp = 0);
    expect(PcLogic(s).deposit(0).ok, isFalse);
    expect(s.team, hasLength(2));
  });

  test('blackout do Red: metade do dinheiro, reset de campo, cura e retorno',
      () {
    final s = GameState.newGame()
      ..money = 3001
      ..mapId = 'route_1'
      ..lastCenterMap = 'viridian_pokecenter'
      ..lastCenterX = 5
      ..lastCenterY = 6
      ..repelSteps = 99
      ..safariBalls = 30
      ..safariSteps = 400;
    s.flags.addAll(['bike', 'surf', 'event_in_safari_zone']);
    final hurt = _mon('bulbasaur', 5)
      ..hp = 1
      ..status = Status.poison;
    s.team.add(hurt);

    final result = BlackoutService.apply(s);
    expect(result.oldMoney, 3001);
    expect(result.newMoney, 1500);
    expect(s.money, 1500);
    expect(s.flags, isNot(contains('bike')));
    expect(s.flags, isNot(contains('surf')));
    expect(s.flags, isNot(contains('event_in_safari_zone')));
    expect(s.repelSteps, 0);
    expect(s.safariBalls, 0);
    expect(s.safariSteps, 0);
    expect(hurt.hp, hurt.maxHp);
    expect(hurt.status, Status.none);
    expect(s.mapId, 'viridian_pokecenter');
    expect(s.x, 5);
    expect(s.y, 6);
  });

  test('encontro selvagem sem time apto dispara blackout em vez de batalha',
      () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'route_1'
      ..money = 1000
      ..lastCenterMap = 'viridian_pokecenter'
      ..lastCenterX = 5
      ..lastCenterY = 6;
    c.state.team.add(_mon('bulbasaur', 5)..hp = 0);

    c.startWild(Maps.get('route_1'));
    expect(c.battle, isNull);
    expect(c.blackoutActive, isTrue);
    expect(c.state.money, 500);
    expect(c.state.mapId, 'viridian_pokecenter');
    expect(c.state.team.first.hp, greaterThan(0));
    expect(c.dialog, isNotNull);
    expect(c.dialog!.pages.join('\n'), contains('apagou'));
    c.closeDialog(0);
    expect(c.blackoutActive, isFalse);
  });

  test('batalha de treinador sem time apto também apaga', () async {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'route_1'
      ..money = 800
      ..lastCenterMap = 'viridian_pokecenter'
      ..lastCenterX = 5
      ..lastCenterY = 6;

    final won = await c.runBattle('trainer_route_22_25_5_rival1');
    expect(won, isFalse);
    expect(c.battle, isNull);
    expect(c.state.money, 400);
    expect(c.state.mapId, 'viridian_pokecenter');
  });

  test('derrota em batalha comum mostra tela preta e apaga', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'route_1'
      ..money = 1000
      ..lastCenterMap = 'viridian_pokecenter'
      ..lastCenterX = 5
      ..lastCenterY = 6;
    c.state.team.add(_mon('bulbasaur', 5)..hp = 0);

    c.finishBattle(BattleResult.lose);
    expect(c.blackoutActive, isTrue);
    expect(c.state.money, 500);
    expect(c.state.mapId, 'viridian_pokecenter');
    expect(c.dialog!.pages.join('\n'), contains('apagou'));
  });

  test('derrota para o rival no laboratório não apaga', () async {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'oaks_lab'
      ..money = 1000
      ..lastCenterMap = 'reds_house_2f'
      ..lastCenterX = 3
      ..lastCenterY = 2;
    c.state.team.add(_mon('bulbasaur', 5));

    expect(
      BlackoutService.isIntroRivalException(
        mapId: 'oaks_lab',
        trainerId: BlackoutService.rivalIntroTrainerId,
      ),
      isTrue,
    );
    final done = c.runBattle(BlackoutService.rivalIntroTrainerId);
    expect(c.battle, isNotNull);
    c.state.team.first.hp = 0;
    c.finishBattle(BattleResult.lose);
    expect(await done, isFalse);
    expect(c.blackoutActive, isFalse);
    expect(c.state.money, 1000);
    expect(c.state.mapId, 'oaks_lab');
    expect(c.dialog!.pages.join('\n'), contains(c.state.rivalName));
  });

  test('veneno fora de batalha causa 1 de dano a cada 4 passos', () {
    final s = GameState.newGame();
    final mon = _mon('bulbasaur', 5)..status = Status.poison;
    final max = mon.maxHp;
    s.team.add(mon);

    for (var step = 1; step <= 3; step++) {
      final r = PoisonService.onStep(s, step);
      expect(r.damaged, 0);
      expect(mon.hp, max);
    }
    final fourth = PoisonService.onStep(s, 4);
    expect(fourth.damaged, 1);
    expect(fourth.anyPoisoned, isTrue);
    expect(mon.hp, max - 1);
    expect(fourth.blackout, isFalse);
  });

  test('veneno que zera o último HP causa desmaio e blackout', () {
    final s = GameState.newGame()
      ..lastCenterMap = 'viridian_pokecenter'
      ..lastCenterX = 5
      ..lastCenterY = 6
      ..money = 500;
    final mon = _mon('bulbasaur', 5)
      ..hp = 1
      ..status = Status.poison;
    s.team.add(mon);

    final r = PoisonService.onStep(s, 4);
    expect(r.faintedNames, [mon.name]);
    expect(mon.fainted, isTrue);
    expect(r.blackout, isTrue);
  });

  test('controlador aplica veneno no overworld e apaga ao zerar', () {
    final c = GameController();
    addTearDown(c.dispose);
    final mon = _mon('bulbasaur', 5)
      ..hp = 1
      ..status = Status.poison;
    c.state
      ..team.add(mon)
      ..mapId = 'route_1'
      ..money = 600
      ..lastCenterMap = 'viridian_pokecenter'
      ..lastCenterX = 5
      ..lastCenterY = 6;

    expect(c.tickOverworldPoison(), isFalse);
    expect(c.tickOverworldPoison(), isFalse);
    expect(c.tickOverworldPoison(), isFalse);
    expect(mon.hp, 1);
    expect(c.tickOverworldPoison(), isTrue);
    expect(c.blackoutActive, isTrue);
    expect(mon.fainted, isFalse);
    expect(mon.hp, mon.maxHp);
    expect(c.state.money, 300);
    expect(c.state.mapId, 'viridian_pokecenter');
    expect(c.dialog, isNotNull);
  });

  test('enfermeira grava o Centro de Cura como último ponto de retorno', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'viridian_pokecenter'
      ..x = 5
      ..y = 6
      ..lastCenterMap = 'reds_house_2f'
      ..lastCenterX = 3
      ..lastCenterY = 2;
    c.state.team.add(_mon('bulbasaur', 5)..hp = 1);
    final nurse = Maps.get('viridian_pokecenter')
        .npcs
        .firstWhere((n) => n.role == NpcRole.nurse);
    c.interactNpc(nurse);
    c.closeDialog(0);
    expect(c.state.lastCenterMap, 'viridian_pokecenter');
    expect(c.state.x, 5);
    expect(c.state.y, 6);
  });

  test('cura grava a frente da enfermeira mesmo com state.x/y defasado', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'viridian_pokecenter'
      ..x = 23
      ..y = 25;
    c.state.team.add(_mon('bulbasaur', 5)..hp = 1);
    final nurse = Maps.get('viridian_pokecenter')
        .npcs
        .firstWhere((n) => n.role == NpcRole.nurse);
    c.interactNpc(nurse, playerX: 3, playerY: 3);
    c.closeDialog(0);

    expect(c.state.lastCenterMap, 'viridian_pokecenter');
    expect(c.state.lastCenterX, 3);
    expect(c.state.lastCenterY, 3);
    final map = Maps.get(c.state.lastCenterMap);
    expect(map.isSolid(c.state.lastCenterX, c.state.lastCenterY), isFalse);
    expect(
        _canReachWarp(map, c.state.lastCenterX, c.state.lastCenterY), isTrue);

    c.state.team.first.hp = 0;
    c.finishBattle(BattleResult.lose);
    expect(c.state.mapId, 'viridian_pokecenter');
    expect(c.state.x, 3);
    expect(c.state.y, 3);
    expect(c.dialog!.pages.join('\n'), contains('apagou'));
  });

  test('save com lastCenter preso atrás do balcão é recuperado', () {
    final s = GameState.newGame()
      ..mapId = 'viridian_pokecenter'
      ..x = 4
      ..y = 1
      ..lastCenterMap = 'viridian_pokecenter'
      ..lastCenterX = 4
      ..lastCenterY = 1;
    s.team.add(_mon('bulbasaur', 5)..hp = 0);

    final result = BlackoutService.apply(s);
    expect(result.mapId, 'viridian_pokecenter');
    final map = Maps.get(result.mapId);
    expect(map.isSolid(result.x, result.y), isFalse);
    expect(_canReachWarp(map, result.x, result.y), isTrue);
  });

  test('corda de fuga usa o ponto seguro gravado pela enfermeira', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'viridian_pokecenter'
      ..x = 23
      ..y = 25;
    c.state.team.add(_mon('bulbasaur', 5)..hp = 1);
    final nurse = Maps.get('viridian_pokecenter')
        .npcs
        .firstWhere((n) => n.role == NpcRole.nurse);
    c.interactNpc(nurse, playerX: 3, playerY: 3);
    c.closeDialog(0);

    c.state
      ..mapId = 'mt_moon_1f'
      ..x = 5
      ..y = 5
      ..addItem('escape_rope', 1);
    expect(c.useEscapeRope(), isTrue);
    expect(c.state.healMap, 'viridian_pokecenter');
    expect(c.state.healX, 3);
    expect(c.state.healY, 3);
    expect(c.state.itemCount('escape_rope'), 0);
  });

  test('todos os Centros têm ponto seguro na frente da enfermeira', () {
    final centers = Maps.all.keys.where(
        (id) => id.endsWith('_pokecenter') || id == 'indigo_plateau_lobby');
    expect(centers.length, 12);
    for (final id in centers) {
      final map = Maps.get(id);
      final spawn = BlackoutService.centerSpawnFor(map);
      expect(spawn, isNotNull, reason: id);
      final (x, y) = spawn!;
      expect(map.isSolid(x, y), isFalse, reason: id);
      expect(BlackoutService.isSafeSpawn(map, x, y), isTrue, reason: id);
      expect(
        map.npcs.any((n) => n.role == NpcRole.nurse && n.x == x && n.y == y),
        isFalse,
        reason: id,
      );
      final nurse = map.npcs.firstWhere((n) => n.role == NpcRole.nurse);
      expect(x, nurse.x, reason: id);
      expect(y, nurse.y + 2, reason: id);
    }
  });

  test('recoverState corrige jogador e último Centro presos', () {
    final stuck = GameState.newGame()
      ..mapId = 'viridian_pokecenter'
      ..x = 4
      ..y = 1
      ..lastCenterMap = 'cerulean_pokecenter'
      ..lastCenterX = 4
      ..lastCenterY = 1;
    expect(BlackoutService.recoverState(stuck), isTrue);
    expect(stuck.x, 3);
    expect(stuck.y, 3);
    expect(stuck.lastCenterX, 3);
    expect(stuck.lastCenterY, 3);

    final valid = GameState.newGame()
      ..mapId = 'viridian_pokecenter'
      ..x = 5
      ..y = 6
      ..lastCenterMap = 'viridian_pokecenter'
      ..lastCenterX = 5
      ..lastCenterY = 6;
    expect(BlackoutService.recoverState(valid), isFalse);
    expect(valid.x, 5);
    expect(valid.y, 6);
  });
}

bool _canReachWarp(MapDef map, int sx, int sy) {
  final seen = <int>{};
  final queue = <(int, int)>[(sx, sy)];
  while (queue.isNotEmpty) {
    final (x, y) = queue.removeAt(0);
    if (!map.inBounds(x, y) || map.isSolid(x, y)) continue;
    if (!seen.add(y * map.width + x)) continue;
    if (map.warps.any((w) => w.x == x && w.y == y)) return true;
    queue.addAll([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]);
  }
  return false;
}
