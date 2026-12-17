import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart'
    show
        CustomPaint,
        Directionality,
        EdgeInsets,
        MaterialApp,
        Scaffold,
        SizedBox,
        TextDirection;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/battle_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/gen1_battle_anim.dart';
import 'package:gpmon/ui/fx/gen1_particles.dart';
import 'package:gpmon/ui/fx/gen1_wavy_screen.dart';
import 'package:gpmon/ui/fx/hud.dart';
import 'package:gpmon/ui/fx/move_anims.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, dynamic> movesJson;
  late Map<String, dynamic> animsJson;

  setUpAll(() async {
    await Data.loadGen1();
    await FxAtlas.load();
    await PixelFont.load();
    await MoveAnims.load();
    await Gen1BattleAnims.load();
    movesJson = jsonDecode(
      await rootBundle.loadString('assets/data/gen1/moves.json'),
    ) as Map<String, dynamic>;
    animsJson = jsonDecode(
      await rootBundle.loadString('assets/data/gen1/battle_anims.json'),
    ) as Map<String, dynamic>;
  });

  test('catálogo cobre os 165 golpes e as tabelas do Red', () {
    final meta = animsJson['meta'] as Map<String, dynamic>;
    expect(meta['moveCount'], 165);
    expect(meta['subanimCount'], 86);
    expect(meta['frameBlockCount'], 122);
    expect(meta['baseCoordCount'], 177);

    final moves = (movesJson['moves'] as List).cast<Map<String, dynamic>>();
    expect(moves.length, 165);
    for (final move in moves) {
      final key = move['key'] as String;
      expect(Gen1BattleAnims.forMove(key), isNotNull, reason: modeMsg(key));
      expect(
        Gen1BattleAnims.forMove(key.toLowerCase()),
        isNotNull,
        reason: '${modeMsg(key)} (id minúsculo)',
      );
    }
  });

  test('todo passo referencia subanimação, quadro, coordenada e tile válidos',
      () {
    final subanims = Gen1BattleAnims.subanims;
    final frameBlocks = Gen1BattleAnims.frameBlocks;
    final baseCoords = Gen1BattleAnims.baseCoords;

    for (final move in _moves(animsJson)) {
      final anim = Gen1BattleAnims.forMove(move)!;
      expect(anim.steps, isNotEmpty, reason: move);
      for (final step in anim.steps) {
        if (step.isEffect) {
          expect(step.effect, startsWith('SE_'),
              reason: '$move ${step.effect}');
          continue;
        }
        expect(step.subanim, inInclusiveRange(0, subanims.length - 1));
        expect(step.tileset, inInclusiveRange(0, 2));
        expect(step.delay, inInclusiveRange(0, 63));
        final maxTile = Gen1BattleAnims.tilesetTileCount(step.tileset);
        final sub = subanims[step.subanim];
        expect(sub.frames, isNotEmpty, reason: '$move subanim vazia');
        for (final frame in sub.frames) {
          expect(frame.frameBlock, inInclusiveRange(0, frameBlocks.length - 1));
          expect(frame.baseCoord, inInclusiveRange(0, baseCoords.length - 1));
          expect(frame.mode, inInclusiveRange(0, 4));
          for (final sprite in frameBlocks[frame.frameBlock]) {
            expect(
              sprite.tile,
              lessThan(maxTile),
              reason:
                  '$move: tile ${sprite.tile} fora do tileset ${step.tileset}',
            );
          }
        }
      }
    }
  });

  test('compila os 165 golpes para jogador e inimigo sem quadro vazio', () {
    final subanims = Gen1BattleAnims.subanims;
    final frameBlocks = Gen1BattleAnims.frameBlocks;
    for (final move in _moves(animsJson)) {
      for (final playerAttacking in [true, false]) {
        final anim = Gen1BattleAnims.forMove(move)!;
        final frames = anim.compile(playerAttacking: playerAttacking);
        expect(frames, isNotEmpty, reason: '$move/$playerAttacking');
        expect(
          anim.durationFrames(playerAttacking: playerAttacking),
          inInclusiveRange(1, 400),
          reason: '$move/$playerAttacking',
        );
        for (final frame in frames) {
          expect(frame.hold, greaterThan(0), reason: '$move/$playerAttacking');
          for (final oam in frame.sprites) {
            final maxTile = Gen1BattleAnims.tilesetTileCount(oam.tileset);
            expect(oam.tile, lessThan(maxTile));
            expect(oam.x, inInclusiveRange(-256, 511));
            expect(oam.y, inInclusiveRange(-256, 511));
          }
        }
        // Nenhuma subanimação pode apontar para quadro inexistente.
        for (final sub in subanims) {
          for (final frame in sub.frames) {
            expect(frame.frameBlock, lessThan(frameBlocks.length));
          }
        }
      }
    }
  });

  testWidgets('pintor desenha os tilesets importados sem exceções',
      (tester) async {
    final anim = Gen1BattleAnims.forMove('EMBER')!;
    final frame = anim
        .compile(playerAttacking: true)
        .firstWhere((f) => f.sprites.isNotEmpty);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          width: 160,
          height: 144,
          child: CustomPaint(
            painter: Gen1AnimPainter(
              frame: frame,
              width: 160,
              arenaHeight: 98,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(Gen1BattleAnims.tilesetImage(0), isNotNull);
    expect(Gen1BattleAnims.tilesetImage(1), isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('batalha Gen 1 usa o caminho fiel ao usar um golpe', (
    tester,
  ) async {
    final ctrl = GameController();
    ctrl.state.options['battleAnimations'] = true;
    ctrl.state.options['textSpeed'] = 'fast';
    final mon = Creature.create('charmander', 10, rng: Random(1));
    mon.moves = [MoveSlot('ember', Data.moves['ember']!.pp)];
    ctrl.state.team.add(mon);
    final battle = Battle(
      playerTeam: ctrl.state.team,
      enemyTeam: [Creature.create('bulbasaur', 4, rng: Random(2))],
      state: ctrl.state,
      rng: Random(7),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BattleOverlay(ctrl: ctrl, battle: battle)),
      ),
    );
    for (var i = 0; i < 1000; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    ctrl.input.down(Btn.a);
    await tester.pump(const Duration(milliseconds: 64));
    ctrl.input.down(Btn.a);

    var faithful = false;
    for (var i = 0; i < 600 && !faithful; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      faithful = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .any((paint) => paint.painter is Gen1AnimPainter);
    }
    expect(faithful, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('batalha Gen 1 ativa a distorção por scanline no Psychic', (
    tester,
  ) async {
    final ctrl = GameController();
    ctrl.state.options['battleAnimations'] = true;
    ctrl.state.options['textSpeed'] = 'fast';
    final mon = Creature.create('abra', 20, rng: Random(1));
    mon.moves = [MoveSlot('psychic_m', Data.moves['psychic_m']!.pp)];
    ctrl.state.team.add(mon);
    final battle = Battle(
      playerTeam: ctrl.state.team,
      enemyTeam: [Creature.create('bulbasaur', 10, rng: Random(2))],
      state: ctrl.state,
      rng: Random(7),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BattleOverlay(ctrl: ctrl, battle: battle)),
      ),
    );
    for (var i = 0; i < 1000; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    ctrl.input.down(Btn.a);
    await tester.pump(const Duration(milliseconds: 64));
    ctrl.input.down(Btn.a);

    var wavy = false;
    for (var i = 0; i < 900 && !wavy; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      wavy = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .any((paint) => paint.painter is Gen1WavyScreenPainter);
    }
    expect(wavy, isTrue);
    expect(tester.takeException(), isNull);
  });

  test('golpes só com efeitos de mon caem no fallback declarativo', () {
    final frames = Gen1BattleAnims.forMove('TACKLE')!.compile(
      playerAttacking: true,
    );
    expect(frames.every((frame) => frame.sprites.isEmpty), isTrue);
  });

  test('modo 2 acumula sprites no mesmo quadro', () {
    final frames = Gen1BattleAnims.forMove('SCRATCH')!.compile(
      playerAttacking: true,
    );
    final first = frames.first;
    final firstSubFrame = Gen1BattleAnims.subanims[15].frames.first;
    final block = Gen1BattleAnims.frameBlocks[firstSubFrame.frameBlock];
    expect(first.sprites.length, greaterThan(block.length));
  });

  test('modo 4 reescreve no destino sem perder o buffer acumulado', () {
    // SUBANIM_0_SLICE: 2+2 sprites (modo 2) e depois 4 no mesmo destino.
    final frames = Gen1BattleAnims.forMove('RAZOR_WIND')!.compile(
      playerAttacking: true,
    );
    expect(frames[0].sprites.length, 4);
    expect(frames[1].sprites.length, 8);
  });

  test('efeitos especiais de mon saem do catálogo com alvo correto', () {
    Iterable<Gen1Atom> atoms(String move) => Gen1BattleAnims.forMove(move)!
        .compile(playerAttacking: true)
        .expand((frame) => frame.atoms)
        .where((atom) => atom.isMonEffect);

    Gen1Atom atom(String move, String kind) =>
        atoms(move).firstWhere((atom) => atom.kind == kind);

    // O mon de quem ataca (hWhoseTurn) desliza/investe.
    expect(atom('DIG', 'monSlideUp').target, Gen1MonTarget.attacker);
    expect(atom('SUBMISSION', 'monSlideOff').target, Gen1MonTarget.attacker);
    expect(
        atom('TACKLE', 'monMoveHorizontally').target, Gen1MonTarget.attacker);
    expect(atom('TACKLE', 'monResetPosition').target, Gen1MonTarget.attacker);
    expect(
        atom('SOFTBOILED', 'monSlideHalfOff').target, Gen1MonTarget.attacker);
    expect(atom('MINIMIZE', 'monMinimize').target, Gen1MonTarget.attacker);
    expect(atom('SPLASH', 'monBounce').target, Gen1MonTarget.attacker);
    expect(atom('TRANSFORM', 'monTransform').target, Gen1MonTarget.attacker);
    expect(atom('SKY_ATTACK', 'monSquish').target, Gen1MonTarget.attacker);

    // As variantes `*_ENEMY_MON_*` usam CallWithTurnFlipped: alvo é o defensor.
    expect(atom('WHIRLWIND', 'monSlideOff').target, Gen1MonTarget.defender);
    expect(atom('SEISMIC_TOSS', 'monHide').target, Gen1MonTarget.defender);
    expect(atom('SEISMIC_TOSS', 'monBlink').target, Gen1MonTarget.defender);
    // Seismic Toss mostra o atacante primeiro e o defensor depois.
    final tossShow = atoms('SEISMIC_TOSS')
        .where((a) => a.kind == 'monShow')
        .map((a) => a.target)
        .toList();
    expect(tossShow, contains(Gen1MonTarget.attacker));
    expect(tossShow, contains(Gen1MonTarget.defender));
  });

  test('golpes só de mon usam o caminho fiel sem sprites', () {
    for (final move in ['TACKLE', 'SPLASH', 'MINIMIZE']) {
      final frames = Gen1BattleAnims.forMove(move)!.compile(
        playerAttacking: true,
      );
      expect(frames.every((frame) => frame.sprites.isEmpty), isTrue,
          reason: move);
      expect(frames.expand((frame) => frame.atoms).any((a) => a.isMonEffect),
          isTrue,
          reason: '$move sem efeito de mon');
    }
  });

  test('partículas de tela saem do catálogo com o tipo certo', () {
    Iterable<Gen1Atom> atoms(String move) => Gen1BattleAnims.forMove(move)!
        .compile(playerAttacking: true)
        .expand((frame) => frame.atoms)
        .where((atom) => atom.isParticleEffect);

    expect(atoms('SURF').map((a) => a.kind), contains('fxWaterDroplets'));
    expect(atoms('PETAL_DANCE').map((a) => a.kind), contains('fxPetals'));
    expect(atoms('RAZOR_LEAF').map((a) => a.kind), contains('fxLeaves'));
    expect(atoms('GROWTH').map((a) => a.kind), contains('fxSpiralBalls'));
    expect(atoms('TELEPORT').map((a) => a.kind), contains('fxShootBalls'));
    // A onda de tela tem átomo próprio (não é partícula).
    expect(atoms('PSYCHIC_M'), isEmpty);
    expect(
      Gen1BattleAnims.forMove('PSYCHIC_M')!
          .compile(playerAttacking: true)
          .expand((frame) => frame.atoms)
          .any((atom) => atom.isWavyEffect),
      isTrue,
    );
  });

  test('SE_WAVY_SCREEN usa a tabela do Red e dura 255 quadros', () {
    for (final move in ['PSYCHIC_M', 'PSYWAVE', 'NIGHT_SHADE']) {
      final wavy = Gen1BattleAnims.forMove(move)!
          .compile(playerAttacking: true)
          .expand((frame) => frame.atoms)
          .where((atom) => atom.isWavyEffect)
          .toList();
      expect(wavy, hasLength(1), reason: move);
      expect(wavy.single.frames, 255, reason: move);
      expect(
        Gen1BattleAnims.forMove(move)!.durationFrames(playerAttacking: true),
        greaterThanOrEqualTo(255),
        reason: move,
      );
    }
    expect(gen1WavyLineOffsets.length, 32);
    expect(gen1WavyLineOffsets.reduce(max), 2);
    expect(gen1WavyLineOffsets.reduce(min), -2);
    expect(gen1WavyOffset(0, 0), 0);
    expect(gen1WavyOffset(5, 0), 1);
    expect(gen1WavyOffset(8, 0), 2);
    expect(gen1WavyOffset(16, 0), 0);
    expect(gen1WavyOffset(21, 0), -1);
    expect(gen1WavyOffset(24, 0), -2);
    expect(gen1WavyOffset(5, 3), gen1WavyOffset(8, 0));
  });

  testWidgets('pintor da onda desenha os quadros sem exceções', (tester) async {
    final image = Gen1BattleAnims.tilesetImage(0);
    expect(image, isNotNull);
    for (final frame in [0, 8, 16, 24, 254]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 160,
            height: 98,
            child: CustomPaint(
              painter: Gen1WavyScreenPainter(
                image: image!,
                frame: frame,
                width: 160,
                arenaHeight: 98,
                scale: 1,
                padding: EdgeInsets.zero,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'quadro $frame');
    }
  });

  testWidgets('pintor de partículas desenha todos os tipos sem exceções',
      (tester) async {
    final image = Gen1BattleAnims.tilesetImage(0);
    expect(image, isNotNull);
    for (final kind in Gen1ParticleKind.values) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 160,
            height: 98,
            child: CustomPaint(
              painter: Gen1ParticlePainter(
                kind: kind,
                t: 0.5,
                playerAttacking: true,
                width: 160,
                arenaHeight: 98,
                image: image,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: kind.name);
    }
  });

  test('transformação do Red difere entre jogador e inimigo', () {
    final pound = Gen1BattleAnims.forMove('POUND')!;
    final player = pound.compile(playerAttacking: true);
    final enemy = pound.compile(playerAttacking: false);
    final playerTop = _avgY(player);
    final enemyTop = _avgY(enemy);
    expect(playerTop, lessThan(70));
    expect(enemyTop, greaterThan(playerTop));
  });
}

Iterable<String> _moves(Map<String, dynamic> json) =>
    (json['moves'] as Map).keys.cast<String>();

double _avgY(List<Gen1AnimFrame> frames) {
  var sum = 0;
  var count = 0;
  for (final frame in frames) {
    for (final oam in frame.sprites) {
      sum += oam.y;
      count++;
    }
  }
  return count == 0 ? 0 : sum / count;
}

String modeMsg(String key) => 'golpe $key sem animação fiel';
