import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:gpmon/ui/battle_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/red_font.dart';
import 'package:gpmon/ui/fx/move_anims.dart';
import 'package:gpmon/ui/safari_hud.dart';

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
  game.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());
  game.overlays.addEntry('safari_hud', (_, __) => const SizedBox.shrink());
  game.overlays.addEntry('battle', (_, __) => const SizedBox.shrink());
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

/// RNG controlável para as ações do Safari: captura (0) ou falha (255),
/// sem fuga acidental, e rolagem fixa de 1–5 para isca/pedra.
class _SafariRng implements Random {
  _SafariRng({this.roll256 = 255, this.effectRoll = 4});

  final int roll256;
  final int effectRoll;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) {
    if (max <= 0) return 0;
    if (max == 256) return roll256;
    if (max == 5) return effectRoll;
    return max ~/ 2;
  }
}

Battle _safariBattle(
  GameState state, {
  String enemy = 'caterpie',
  int level = 5,
  Random? rng,
}) {
  if (state.team.isEmpty) {
    state.team.add(Creature.create('bulbasaur', 10, rng: Random(1)));
  }
  return Battle(
    playerTeam: state.team,
    enemyTeam: [Creature.create(enemy, level, rng: Random(2))],
    state: state,
    isSafari: true,
    rng: rng ?? _SafariRng(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await Scripts.load();
    await FxAtlas.load();
    await RedFont.load();
    await MoveAnims.load();
    await AudioService.instance.init(
      backend: _SilentBackend(),
      manifest: const AudioManifest({}),
      loadPrefs: false,
    );
  });

  test('portão do Safari cobra ¥500 e dá 30 esferas e 502 passos', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'safari_zone_gate'
      ..money = 650
      ..flags.add('intro');
    final worker = Maps.get('safari_zone_gate').npcs.firstWhere(
          (n) =>
              n.properties['textId'] ==
              'TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER1',
        );

    c.interactNpc(worker);
    expect(c.dialog, isNotNull);
    expect(c.dialog!.choices, hasLength(2));

    c.closeDialog(0);
    expect(c.state.money, 150);
    expect(c.safariActive, isTrue);
    expect(c.state.safariBalls, 30);
    expect(c.state.safariSteps, 502);
    expect(c.dialog, isNotNull);
    expect(c.dialog!.pages.join('\n'), contains('POKé BOLAS'));
    c.closeDialog(0);
  });

  test('portão do Safari recusa sem dinheiro e não ativa a caçada', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'safari_zone_gate'
      ..money = 499
      ..flags.add('intro');
    final worker = Maps.get('safari_zone_gate').npcs.firstWhere(
          (n) =>
              n.properties['textId'] ==
              'TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER1',
        );

    c.interactNpc(worker);
    c.closeDialog(0);

    expect(c.state.money, 499);
    expect(c.safariActive, isFalse);
    expect(c.state.safariBalls, 0);
    expect(c.state.safariSteps, 0);
    expect(c.dialog!.pages.join('\n'), contains('insuficiente'));
    c.closeDialog(0);
  });

  test('worker 2 explica as regras da Zona do Safari', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'safari_zone_gate'
      ..flags.add('intro');
    final worker = Maps.get('safari_zone_gate').npcs.firstWhere(
          (n) =>
              n.properties['textId'] ==
              'TEXT_SAFARIZONEGATE_SAFARI_ZONE_WORKER2',
        );

    c.interactNpc(worker);
    expect(c.dialog!.choices, hasLength(2));
    c.closeDialog(0);
    expect(c.dialog!.pages.join('\n'), contains('4 áreas'));
    c.closeDialog(0);
  });

  test('sair cedo pergunta SIM/NÃO e só encerra no SIM', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'safari_zone_center'
      ..safariBalls = 12
      ..safariSteps = 300
      ..flags.add('event_in_safari_zone');

    c.onMapEntered('safari_zone_gate');
    expect(c.dialog!.choices, hasLength(2));
    expect(c.safariActive, isTrue);

    c.closeDialog(1);
    expect(c.safariActive, isTrue);
    expect(c.state.safariBalls, 12);
    expect(c.state.safariSteps, 300);
    expect(c.dialog!.pages.join('\n'), contains('Boa sorte'));
    c.closeDialog(0);

    c.onMapEntered('safari_zone_gate');
    c.closeDialog(0);
    expect(c.safariActive, isFalse);
    expect(c.state.safariBalls, 0);
    expect(c.state.safariSteps, 0);
    expect(c.dialog!.pages.join('\n'), contains('Devolva'));
    c.closeDialog(0);
  });

  test('passos do Safari decrementam e o game over encerra a caçada', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'safari_zone_north'
      ..flags.add('event_in_safari_zone')
      ..safariBalls = 30
      ..safariSteps = 2;

    expect(c.tickSafariStep(), isFalse);
    expect(c.state.safariSteps, 1);
    expect(c.safariActive, isTrue);

    expect(c.tickSafariStep(), isTrue);
    expect(c.state.safariSteps, 0);
    expect(c.state.safariBalls, 0);
    expect(c.safariActive, isFalse);
    expect(c.state.flags, contains('event_safari_game_over'));
    expect(c.dialog!.pages.join('\n'), contains('tempo acabou'));
    c.closeDialog(0);

    expect(c.tickSafariStep(), isFalse);
    expect(c.state.safariSteps, 0);
  });

  test('HUD do Safari só aparece dentro da área e sem modal', () {
    final c = GameController()..newGame();
    addTearDown(c.dispose);
    c.game!.overlays.addEntry('dialog', (_, __) => const SizedBox.shrink());
    c.state
      ..mapId = 'safari_zone_center'
      ..flags.add('event_in_safari_zone')
      ..safariBalls = 30
      ..safariSteps = 502;
    expect(c.safariHudVisible, isTrue);

    c.state.mapId = 'safari_zone_gate';
    expect(c.safariHudVisible, isFalse);

    c.state.mapId = 'safari_zone_center';
    c.showDialog(['...']);
    expect(c.safariHudVisible, isFalse);
    c.closeDialog(0);

    c.state.flags.remove('event_in_safari_zone');
    expect(c.safariHudVisible, isFalse);
  });

  testWidgets('HUD do Safari mostra passos e esferas', (tester) async {
    final c = GameController()..newGame();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'safari_zone_center'
      ..flags.add('event_in_safari_zone')
      ..safariBalls = 7
      ..safariSteps = 502;

    await tester.pumpWidget(
      MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(body: SafariHudOverlay(ctrl: c))),
    );
    await tester.pump();

    expect(find.text('502/500'), findsOneWidget);
    expect(
      find.text(Data.format(
        'battle_safari_ball',
        {'count': '07'},
        'BALL×{count}',
      )),
      findsOneWidget,
    );
  });

  test('esfera do Safari captura, gasta uma esfera e encerra a batalha', () {
    final s = GameState.newGame()
      ..mapId = 'safari_zone_center'
      ..flags.add('event_in_safari_zone')
      ..safariBalls = 30;
    final b = _safariBattle(s, rng: _SafariRng(roll256: 0));

    final ev = b.useSafariBall();

    expect(s.safariBalls, 29);
    expect(b.captured, isNotNull);
    expect(b.over, isTrue);
    expect(ev.any((e) => e.kind == EvKind.shake && e.ok), isTrue);
    expect(ev.where((e) => e.kind == EvKind.end).single.result,
        BattleResult.caught);
  });

  test('última esfera que falha encerra o jogo do Safari sem esferas', () {
    final s = GameState.newGame()
      ..mapId = 'safari_zone_center'
      ..flags.add('event_in_safari_zone')
      ..safariBalls = 1;
    final b =
        _safariBattle(s, enemy: 'bulbasaur', rng: _SafariRng(roll256: 149));

    final ev = b.useSafariBall();

    expect(s.safariBalls, 0);
    expect(b.captured, isNull);
    expect(b.over, isTrue);
    expect(
        ev.where((e) => e.kind == EvKind.end).single.result, BattleResult.run);
    expect(
      ev.where((e) => e.kind == EvKind.msg).map((e) => e.text).join('\n'),
      contains('sem POKé BOLAS DE SAFARI'),
    );
  });

  test('isca reduz a captura pela metade e acalma o selvagem', () {
    final s = GameState.newGame()
      ..mapId = 'safari_zone_center'
      ..flags.add('event_in_safari_zone')
      ..safariBalls = 30;
    final b = _safariBattle(s, enemy: 'bulbasaur', rng: _SafariRng());

    final ev = b.throwSafariBait();

    expect(b.safariCatchRate, 45 >> 1);
    expect(b.safariBaitFactor, 4);
    expect(b.safariEscapeFactor, 0);
    expect(b.over, isFalse);
    expect(ev.map((e) => e.text).join('\n'), contains('comendo'));
  });

  test('pedra dobra a captura, acalma e pode deixar o selvagem furioso', () {
    final s = GameState.newGame()
      ..mapId = 'safari_zone_center'
      ..flags.add('event_in_safari_zone')
      ..safariBalls = 30;
    final b = _safariBattle(s, enemy: 'bulbasaur', rng: _SafariRng());

    final ev = b.throwSafariRock();

    expect(b.safariCatchRate, 90);
    expect(b.safariBaitFactor, 0);
    expect(b.safariEscapeFactor, 4);
    expect(b.over, isFalse);
    expect(ev.map((e) => e.text).join('\n'), contains('furioso'));
  });

  test('fator de fuga chegando a zero restaura a taxa de captura', () {
    final s = GameState.newGame()
      ..mapId = 'safari_zone_center'
      ..flags.add('event_in_safari_zone')
      ..safariBalls = 30;
    final b = _safariBattle(
      s,
      enemy: 'bulbasaur',
      rng: _SafariRng(effectRoll: 0),
    );

    b.throwSafariRock();

    expect(b.safariEscapeFactor, 0);
    expect(b.safariCatchRate, 45);
    expect(b.over, isFalse);
  });

  test('selvagem rápido foge após a ação e selvagem lento pode fugir', () {
    final fast = GameState.newGame()
      ..mapId = 'safari_zone_center'
      ..flags.add('event_in_safari_zone')
      ..safariBalls = 30;
    final bf = _safariBattle(
      fast,
      enemy: 'electrode',
      level: 50,
      rng: _SafariRng(),
    );
    final evF = bf.throwSafariRock();
    expect(bf.over, isTrue);
    expect(
        evF.where((e) => e.kind == EvKind.end).single.result, BattleResult.run);
    expect(evF.map((e) => e.text).join('\n'), contains('fugiu'));

    final slow = GameState.newGame()
      ..mapId = 'safari_zone_center'
      ..flags.add('event_in_safari_zone')
      ..safariBalls = 30;
    final bs = _safariBattle(
      slow,
      enemy: 'bulbasaur',
      rng: _SafariRng(roll256: 0, effectRoll: 0),
    );
    final evS = bs.throwSafariBait();
    expect(bs.over, isTrue);
    expect(evS.map((e) => e.text).join('\n'), contains('fugiu'));
  });

  test('fugir no Safari sempre funciona', () {
    final s = GameState.newGame()
      ..mapId = 'safari_zone_center'
      ..flags.add('event_in_safari_zone')
      ..safariBalls = 30;
    final b = _safariBattle(s);
    final ev = b.run();
    expect(b.over, isTrue);
    expect(
        ev.where((e) => e.kind == EvKind.end).single.result, BattleResult.run);
  });

  test('encontro em mapa do Safari marca a batalha como Safari', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'safari_zone_center'
      ..flags.add('event_in_safari_zone')
      ..team.add(Creature.create('bulbasaur', 10, rng: Random(1)));
    c.startWild(Maps.get('safari_zone_center'));
    expect(c.battle, isNotNull);
    expect(c.battle!.isSafari, isTrue);
  });

  test('save preserva esferas e passos do Safari', () {
    final s = GameState.newGame()
      ..safariBalls = 12
      ..safariSteps = 345;
    final copy = GameState.fromJson(s.toJson());
    expect(copy.safariBalls, 12);
    expect(copy.safariSteps, 345);
  });

  testWidgets('batalha do Safari mostra BALL/ISCA/PEDRA/FUGIR sem jogador',
      (tester) async {
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'safari_zone_center'
      ..flags.add('event_in_safari_zone')
      ..safariBalls = 30
      ..safariSteps = 502
      ..options['battleAnimations'] = false
      ..options['textSpeed'] = 'fast';
    c.state.team.add(Creature.create('bulbasaur', 5, rng: Random(1)));
    final b = Battle(
      playerTeam: c.state.team,
      enemyTeam: [Creature.create('caterpie', 5, rng: Random(2))],
      state: c.state,
      isSafari: true,
      rng: _SafariRng(),
    );

    await tester.pumpWidget(
      MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(body: BattleOverlay(ctrl: c, battle: b))),
    );
    for (var i = 0; i < 400; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(tester.takeException(), isNull);
    final texts = [
      for (final t in tester.widgetList<RedText>(find.byType(RedText))) t.text,
    ];
    expect(texts, contains(Data.string('battle_safari_bait', 'ISCA')));
    expect(texts, contains(Data.string('battle_safari_rock', 'PEDRA')));
    expect(texts, contains(Data.string('battle_run', 'FUGIR')));
    expect(
      texts,
      contains(Data.format(
        'battle_safari_ball',
        {'count': '30'},
        'BALL×{count}',
      )),
    );
    expect(texts, isNot(contains(Data.string('battle_fight', 'LUTAR'))));
    expect(find.byKey(const Key('battle-player-info')), findsNothing);
  });

  testWidgets('portão do Safari bloqueia a entrada sem pagar', (tester) async {
    final c = GameController()..newGame();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'safari_zone_gate'
      ..x = 3
      ..y = 1
      ..dir = Dir.up.index
      ..money = 650
      ..flags.add('intro');
    final game = await _bootAndPaint(tester, c);

    c.input.down(Btn.up);
    game.update(0.016);
    c.input.up(Btn.up);
    for (var i = 0; i < 40; i++) {
      game.update(0.016);
    }
    game.syncState();

    expect(c.state.mapId, 'safari_zone_gate');
    expect(c.safariActive, isFalse);
    expect(c.dialog, isNotNull);
    expect(c.dialog!.choices, hasLength(2));

    c.closeDialog(0);
    expect(c.state.money, 150);
    expect(c.safariActive, isTrue);
    expect(c.dialog!.pages.join('\n'), contains('POKé BOLAS'));

    c.closeDialog(0);
    for (var i = 0; i < 120; i++) {
      game.update(0.016);
    }
    game.syncState();

    expect(c.state.mapId, 'safari_zone_center');
    expect(c.safariHudVisible, isTrue);
  });

  testWidgets('andar no Safari consuma um passo por casa', (tester) async {
    final map = Maps.get('safari_zone_center');
    int? sx, sy;
    for (var y = 1; y < map.height - 1 && sx == null; y++) {
      for (var x = 1; x < map.width - 1; x++) {
        if (map.isSolid(x, y) ||
            map.isSolid(x, y - 1) ||
            map.isTallGrass(x, y) ||
            map.isTallGrass(x, y - 1) ||
            map.warpAt(x, y) != null ||
            map.warpAt(x, y - 1) != null) {
          continue;
        }
        sx = x;
        sy = y;
        break;
      }
    }
    expect(sx, isNotNull);

    final c = GameController()..newGame();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'safari_zone_center'
      ..x = sx!
      ..y = sy!
      ..dir = Dir.up.index
      ..flags.addAll(['intro', 'event_in_safari_zone'])
      ..safariBalls = 30
      ..safariSteps = 502;
    final game = await _bootAndPaint(tester, c);

    c.input.down(Btn.up);
    game.update(0.016);
    c.input.up(Btn.up);
    for (var i = 0; i < 40; i++) {
      game.update(0.016);
    }
    game.syncState();

    expect(c.state.y, sy - 1);
    expect(c.state.safariSteps, 501);
  });

  testWidgets('acabar os passos no mundo dispara o game over e volta ao portão',
      (tester) async {
    final map = Maps.get('safari_zone_center');
    int? sx, sy;
    for (var y = 1; y < map.height - 1 && sx == null; y++) {
      for (var x = 1; x < map.width - 1; x++) {
        if (map.isSolid(x, y) ||
            map.isSolid(x, y - 1) ||
            map.isTallGrass(x, y) ||
            map.isTallGrass(x, y - 1) ||
            map.warpAt(x, y) != null ||
            map.warpAt(x, y - 1) != null) {
          continue;
        }
        sx = x;
        sy = y;
        break;
      }
    }
    expect(sx, isNotNull);

    final c = GameController()..newGame();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'safari_zone_center'
      ..x = sx!
      ..y = sy!
      ..dir = Dir.up.index
      ..flags.addAll(['intro', 'event_in_safari_zone'])
      ..safariBalls = 30
      ..safariSteps = 1;
    final game = await _bootAndPaint(tester, c);

    c.input.down(Btn.up);
    game.update(0.016);
    c.input.up(Btn.up);
    for (var i = 0; i < 40; i++) {
      game.update(0.016);
    }
    game.syncState();

    expect(c.safariActive, isFalse);
    expect(c.state.flags, contains('event_safari_game_over'));
    expect(c.dialog, isNotNull);
    expect(c.dialog!.pages.join('\n'), contains('acabou'));

    c.closeDialog(0);
    for (var i = 0; i < 120; i++) {
      game.update(0.016);
    }
    game.syncState();

    expect(c.state.mapId, 'safari_zone_gate');
  });
}
