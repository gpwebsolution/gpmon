import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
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

Future<void> _bootAndPaint(WidgetTester tester, GameController ctrl) async {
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

  testWidgets('o mundo Gen 1 carrega e desenha o quarto do Red',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    await _bootAndPaint(tester, ctrl);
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
