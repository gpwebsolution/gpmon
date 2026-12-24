import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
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

Future<void> _settle(GameController c, List<String> errors,
    {Future<void> Function()? pump}) async {
  for (var i = 0; i < 80; i++) {
    if (pump != null) {
      await pump();
    } else {
      await Future<void>.delayed(Duration.zero);
    }
    var acted = false;
    final d = c.dialog;
    if (d != null) {
      if (d.pages.any((p) => p.startsWith('Erro no evento'))) {
        errors.add(d.pages.join(' | '));
      }
      // Menus de lista (ex.: Badge House) só terminam com B/cancelar.
      c.closeDialog(d.choices.length > 2 ? -1 : 0);
      acted = true;
    }
    if (c.battle != null) {
      c.finishBattle(BattleResult.win);
      acted = true;
    }
    if (c.pcOpen) {
      c.closePc();
      acted = true;
    }
    if (c.activeShop != null) {
      c.closeShop();
      acted = true;
    }
    if (c.dexOpen) {
      c.closeDex();
      acted = true;
    }
    if (c.slotsOpen) {
      c.closeSlots();
      acted = true;
    }
    if (c.screens.top == AppScreen.menu) {
      c.closePause();
      acted = true;
    }
    if (c.screens.top == AppScreen.testPanel) {
      c.closeTestPanel();
      acted = true;
    }
    if (!acted) break;
  }
}

Future<RpgGame> _bootGame(WidgetTester tester, GameController ctrl) async {
  final game = RpgGame(ctrl);
  ctrl.game = game;
  for (final entry in const [
    'dialog',
    'battle',
    'pause',
    'slots',
    'shop',
    'dex',
    'test_panel',
    'pc',
    'ending',
    'hint',
    'safari_hud',
  ]) {
    game.overlays.addEntry(entry, (_, __) => const SizedBox.shrink());
  }
  game.onGameResize(Vector2(160, 144));
  await tester.runAsync(game.onLoad);
  await tester.pump();
  return game;
}

void _face(RpgGame game, GameController ctrl, int tx, int ty, Dir dir) {
  final px = tx - dir.dx;
  final py = ty - dir.dy;
  game.debugPlace(px, py, dir);
  ctrl.state
    ..x = px
    ..y = py
    ..dir = dir.index;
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

  test('NPCs, treinadores derrotados, estáticos e trocas dos 222 mapas',
      () async {
    final errors = <String>[];
    for (final map in Maps.all.values) {
      final ctrl = GameController();
      ctrl.state = GameState.newGame()..mapId = map.id;
      ctrl.giveCreature('pikachu', 50);
      ctrl.screens.resetTo(AppScreen.overworld);
      for (final npc in map.npcs) {
        ctrl.state.flags.clear();
        ctrl.input.reset();
        ctrl.interactNpc(npc);
        await _settle(ctrl, errors);
        final isTrainer = npc.role == NpcRole.trainer || npc.trainerId != null;
        if (isTrainer) {
          ctrl.state.flags.add('beat:${npc.trainerId ?? npc.id}');
          ctrl.interactNpc(npc);
          await _settle(ctrl, errors);
        }
        if (npc.properties['staticSpecies'] is String) {
          ctrl.state.flags.clear();
          ctrl.startStatic(npc);
          await _settle(ctrl, errors);
        }
        expect(ctrl.dialog, isNull,
            reason: 'diálogo preso em ${map.id}/${npc.id}');
        expect(ctrl.battle, isNull,
            reason: 'batalha presa em ${map.id}/${npc.id}');
      }
      ctrl.dispose();
    }
    expect(errors, isEmpty, reason: 'scripts retornaram erro');
  });

  testWidgets('placas, itens, eventos ocultos e estáticos interagem sem crash',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.state = GameState.newGame()..flags.add('intro');
    ctrl.giveCreature('pikachu', 50);
    final game = await _bootGame(tester, ctrl);
    final errors = <String>[];
    final maps = Maps.all.values.toList();

    for (final map in maps) {
      ctrl.state = GameState.newGame()
        ..mapId = map.id
        ..flags.add('intro');
      ctrl.giveCreature('pikachu', 50);
      ctrl.screens.resetTo(AppScreen.overworld);
      ctrl.input.reset();
      game.debugLoadMap(map.id, 0, 0, Dir.down);

      final signCoords = <String>{
        ...map.signs.keys,
        ...map.signScripts.keys,
        ...map.signTextIds.keys,
      };
      for (final coord in signCoords) {
        final parts = coord.split(',');
        final tx = int.parse(parts[0]);
        final ty = int.parse(parts[1]);
        _face(game, ctrl, tx, ty, Dir.up);
        game.interact();
        await _settle(ctrl, errors, pump: tester.pump);
      }

      for (final item in map.items) {
        if (!floorItemVisible(item, ctrl.state.flags)) continue;
        _face(game, ctrl, item.x, item.y, Dir.up);
        game.interact();
        await _settle(ctrl, errors, pump: tester.pump);
      }

      final rawHidden = map.properties['hiddenEvents'];
      if (rawHidden is List) {
        for (final entry in rawHidden) {
          if (entry is! List || entry.length < 3) continue;
          final tx = (entry[0] as num?)?.toInt() ?? 0;
          final ty = (entry[1] as num?)?.toInt() ?? 0;
          final function = entry[2].toString();
          final arg = entry.length > 3 ? entry[3] : null;
          final facing = requiredHiddenFacing(function, arg) ?? Dir.down;
          ctrl.state.flags.clear();
          _face(game, ctrl, tx, ty, facing);
          game.interact();
          await _settle(ctrl, errors, pump: tester.pump);
        }
      }

      for (final npc in map.npcs) {
        if (npc.properties['staticSpecies'] is! String) continue;
        ctrl.state = GameState.newGame()
          ..mapId = map.id
          ..flags.add('intro');
        ctrl.giveCreature('pikachu', 50);
        ctrl.screens.resetTo(AppScreen.overworld);
        game.debugLoadMap(map.id, 0, 0, Dir.down);
        _face(game, ctrl, npc.x, npc.y, Dir.down);
        game.interact();
        await _settle(ctrl, errors, pump: tester.pump);
      }
      expect(tester.takeException(), isNull, reason: 'mapa ${map.id}');
    }
    await tester.pump(const Duration(seconds: 5));
    expect(errors, isEmpty, reason: 'scripts retornaram erro');
  });

  testWidgets('monkey: 5000 entradas aleatórias nos 222 mapas sem crash',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.state = GameState.newGame()..flags.add('intro');
    ctrl.giveCreature('pikachu', 50);
    final game = await _bootGame(tester, ctrl);
    final maps = Maps.all.values.toList();
    final rng = Random(20261220);
    const buttons = [
      Btn.a,
      Btn.b,
      Btn.up,
      Btn.down,
      Btn.left,
      Btn.right,
      Btn.start,
      Btn.select,
    ];
    final errors = <String>[];

    (int, int) freeSpot(MapDef map) {
      for (var y = 0; y < map.height; y++) {
        for (var x = 0; x < map.width; x++) {
          if (map.inBounds(x, y) && !map.isSolid(x, y) && !map.isWater(x, y)) {
            return (x, y);
          }
        }
      }
      return (0, 0);
    }

    var current = maps.first;
    var spot = freeSpot(current);
    for (var step = 0; step < 5000; step++) {
      if (step % 20 == 0) {
        current = maps[rng.nextInt(maps.length)];
        spot = freeSpot(current);
        ctrl.state = GameState.newGame()
          ..mapId = current.id
          ..x = spot.$1
          ..y = spot.$2
          ..flags.add('intro');
        ctrl.giveCreature('pikachu', 50);
        ctrl.input.reset();
        ctrl.screens.resetTo(AppScreen.overworld);
        game.debugLoadMap(current.id, spot.$1, spot.$2, Dir.down);
      }
      final b = buttons[rng.nextInt(buttons.length)];
      ctrl.input.down(b);
      for (var i = 0; i < 4; i++) {
        game.update(0.016);
        await tester.pump(const Duration(milliseconds: 16));
        if (ctrl.battle != null) ctrl.finishBattle(BattleResult.run);
        if (ctrl.dialog != null) ctrl.closeDialog(0);
      }
      ctrl.input.up(b);
      await _settle(ctrl, errors, pump: tester.pump);
      final e = tester.takeException();
      if (e != null) {
        fail('passo $step (${current.id}, $b): $e');
      }
      expect(ctrl.screens.screens, isNotEmpty);
    }
    await tester.pump(const Duration(seconds: 5));
    expect(errors, isEmpty, reason: 'scripts retornaram erro');
  });
}
