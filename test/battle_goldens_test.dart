import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/battle/battle_viewport.dart';
import 'package:gpmon/ui/battle/trainer_vs.dart';
import 'package:gpmon/ui/battle_overlay.dart';
import 'package:gpmon/ui/dex_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/creature_sprite.dart';
import 'package:gpmon/ui/fx/move_anims.dart';
import 'package:gpmon/ui/fx/palette.dart';
import 'package:gpmon/ui/fx/palette_image.dart';
import 'package:gpmon/ui/gb.dart';
import 'package:gpmon/ui/fx/red_font.dart';

const _goldenKey = Key('battle-v4-golden');
const _battleSize = Size(540, 780);

class _BattleGoldenComparator extends LocalFileComparator {
  _BattleGoldenComparator(super.testFile);

  static const double _tolerance = 0.005;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    if (autoUpdateGoldenFiles) {
      await update(golden, imageBytes);
      return true;
    }
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    final passed = result.passed || result.diffPercent <= _tolerance;
    if (passed) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}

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

Future<void> _loadUiFonts() async {
  final loader = FontLoader('PixelifySans')
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Bold.ttf'));
  await loader.load();
}

void _installComparator(WidgetTester tester) {
  final previous = goldenFileComparator;
  goldenFileComparator = _BattleGoldenComparator(
    Uri.parse('test/battle_goldens_test.dart'),
  );
  addTearDown(() => goldenFileComparator = previous);
}

Widget _framed(PaletteMode mode, Widget child) => RepaintBoundary(
      key: _goldenKey,
      child: PaletteService.apply(mode, child),
    );

Future<void> _pumpBattle(
  WidgetTester tester,
  GameController ctrl,
  Battle battle,
  PaletteMode mode, {
  Size size = _battleSize,
  bool animations = false,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  Data.language = 'pt';
  ctrl.state.options['language'] = 'pt';
  ctrl.state.options['battleAnimations'] = animations;
  ctrl.state.options['textSpeed'] = 'fast';
  await tester.pumpWidget(_framed(
    mode,
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: Scaffold(body: BattleOverlay(ctrl: ctrl, battle: battle)),
      ),
    ),
  ));
}

Future<void> _pumpFrames(WidgetTester tester, int frames) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Mesma métrica de `tools/build_map_palettes.py` (HSV 60–180°, S>0.12, V>0.10).
bool _isGreenPixel(int r, int g, int b) {
  final rn = r / 255.0;
  final gn = g / 255.0;
  final bn = b / 255.0;
  final maxc = max(rn, max(gn, bn));
  final minc = min(rn, min(gn, bn));
  final delta = maxc - minc;
  final s = maxc == 0 ? 0.0 : delta / maxc;
  final v = maxc;
  if (delta == 0) return false;
  double h;
  if (maxc == rn) {
    h = ((gn - bn) / delta) % 6;
  } else if (maxc == gn) {
    h = (bn - rn) / delta + 2;
  } else {
    h = (rn - gn) / delta + 4;
  }
  h /= 6;
  if (h < 0) h += 1;
  return h >= 60 / 360 && h <= 180 / 360 && s > 0.12 && v > 0.10;
}

Future<({double green, double luma, int w, int h})> _pngStats(
  String path,
) async {
  final bytes = await File(path).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final img = frame.image;
  final data = await img.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  final raw = data!.buffer.asUint8List();
  var green = 0;
  var luma = 0.0;
  final total = img.width * img.height;
  for (var i = 0; i < total * 4; i += 4) {
    final r = raw[i];
    final g = raw[i + 1];
    final b = raw[i + 2];
    if (_isGreenPixel(r, g, b)) green++;
    luma += 0.299 * r + 0.587 * g + 0.114 * b;
  }
  img.dispose();
  codec.dispose();
  return (
    green: green / total,
    luma: luma / total,
    w: img.width,
    h: img.height
  );
}

Future<void> _settleImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pump();
}

Future<bool> _toMain(WidgetTester tester) async {
  for (var i = 0; i < 1400; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (i % 8 == 0 &&
        find.byKey(const Key('battle-main-menu')).evaluate().isNotEmpty) {
      return true;
    }
  }
  return false;
}

const _battleGoldenSpecies = [
  'charmander',
  'pidgey',
  'charmeleon',
  'bulbasaur',
  'ivysaur',
  'venusaur',
];

Future<void> _warmBattleAssets(
  WidgetTester tester, {
  Iterable<String> species = _battleGoldenSpecies,
}) async {
  await tester.runAsync(() async {
    for (final id in species) {
      final sp = Data.species[id];
      if (sp == null || sp.palette == null) continue;
      for (final palette in [sp.palette!, GbTones.list]) {
        await PaletteImageCache.imageFor(sp.iconAsset, palette);
        await PaletteImageCache.imageFor(sp.frontAsset, palette);
        await PaletteImageCache.imageFor(sp.backAsset, palette);
      }
    }
    for (final asset in [
      battleBgAsset('grass'),
      battleBgTallAsset('grass'),
      battlePlatformAsset('grass'),
      for (final sprite in const [
        'trainer_class_youngster',
        'trainer_leader_rock',
        'trainer_champion',
        'trainer_youngster',
      ])
        trainerVsBackdrop(sprite),
    ]) {
      await PaletteImageCache.imageFor(asset, GbTones.list);
    }
  });
}

Future<void> _precacheSpecies(
  WidgetTester tester,
  Iterable<String> species,
  BuildContext context,
) async {
  await tester.runAsync(() async {
    for (final id in species) {
      final sp = Data.species[id];
      if (sp == null || sp.palette == null) continue;
      await precacheImage(AssetImage(sp.iconAsset), context);
      await precacheImage(AssetImage(sp.frontAsset), context);
      await precacheImage(AssetImage(sp.backAsset), context);
    }
  });
  await tester.pump();
}

Battle _wild(GameController ctrl) {
  if (ctrl.state.team.isEmpty) {
    ctrl.state.team.add(Creature.create('charmander', 8));
  }
  return Battle(
    playerTeam: ctrl.state.team,
    enemyTeam: [Creature.create('pidgey', 4)],
    state: ctrl.state,
    rng: Random(7),
  );
}

Battle _trainerBattle(
  GameController ctrl, {
  required String sprite,
  required String name,
}) {
  if (ctrl.state.team.isEmpty) {
    ctrl.state.team.add(Creature.create('charmander', 8));
  }
  return Battle(
    playerTeam: ctrl.state.team,
    enemyTeam: [Creature.create('pidgey', 4)],
    state: ctrl.state,
    isTrainer: true,
    trainerName: name,
    trainerSprite: sprite,
    rng: Random(7),
  );
}

Future<void> _precacheBattleAssets(WidgetTester tester) async {
  final context = tester.element(find.byType(BattleOverlay));
  await _precacheSpecies(tester, const ['charmander', 'pidgey'], context);
  await tester.runAsync(() async {
    for (final asset in [
      battleBgAsset('grass'),
      battleBgTallAsset('grass'),
      battlePlatformAsset('grass'),
      for (final sprite in const [
        'trainer_class_youngster',
        'trainer_leader_rock',
        'trainer_champion',
        'trainer_youngster',
      ])
        trainerVsBackdrop(sprite),
    ]) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pump();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
    await FxAtlas.load();
    await RedFont.load();
    await MoveAnims.load();
    await _loadUiFonts();
  });

  setUp(PaletteImageCache.clear);

  for (final mode in [PaletteMode.sgb, PaletteMode.gb]) {
    final tag = mode == PaletteMode.sgb ? 'cor' : 'verde';

    testWidgets('golden batalha selvagem em $tag', (tester) async {
      _installComparator(tester);
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      final battle = _wild(ctrl);
      await _warmBattleAssets(tester);
      await _pumpBattle(tester, ctrl, battle, mode);
      await _precacheBattleAssets(tester);
      expect(await _toMain(tester), isTrue);
      await _pumpFrames(tester, 120);
      await _precacheBattleAssets(tester);
      await _settleImages(tester);
      await expectLater(
        find.byKey(_goldenKey),
        matchesGoldenFile('goldens/battle/v4_selvagem_$tag.png'),
      );
    });

    for (final scenario in const [
      ('treinador', 'trainer_class_youngster', 'Treinador Jovem'),
      ('lider', 'trainer_leader_rock', 'Líder Pedra'),
      ('campeao', 'trainer_champion', 'Campeão'),
    ]) {
      testWidgets('golden batalha ${scenario.$1} em $tag', (tester) async {
        _installComparator(tester);
        final ctrl = GameController();
        addTearDown(ctrl.dispose);
        final battle = _trainerBattle(
          ctrl,
          sprite: scenario.$2,
          name: scenario.$3,
        );
        await _warmBattleAssets(tester);
        await _pumpBattle(tester, ctrl, battle, mode, animations: true);
        await _precacheBattleAssets(tester);
        var captured = false;
        for (var i = 0; i < 2400; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          final found = find.byType(TrainerVsBar).evaluate();
          if (found.isEmpty) continue;
          final bar = tester.widget<TrainerVsBar>(find.byType(TrainerVsBar));
          if (bar.reveal >= 0.999 && bar.spriteOpacity >= 0.999) {
            captured = true;
            break;
          }
        }
        expect(captured, isTrue, reason: 'VS de ${scenario.$1} apareceu');
        await expectLater(
          find.byKey(_goldenKey),
          matchesGoldenFile(
            'goldens/battle/v4_${scenario.$1}_$tag.png',
          ),
        );
      });
    }

    testWidgets('golden batalha captura em $tag', (tester) async {
      _installComparator(tester);
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      ctrl.state.items.clear();
      ctrl.state.addItem('poke_ball', 5);
      final battle = _wild(ctrl);
      await _warmBattleAssets(tester);
      await _pumpBattle(tester, ctrl, battle, mode);
      await _precacheBattleAssets(tester);
      expect(await _toMain(tester), isTrue);
      await _precacheBattleAssets(tester);
      ctrl.input.down(Btn.down);
      await _pumpFrames(tester, 6);
      ctrl.input.down(Btn.a);
      await _pumpFrames(tester, 24);
      ctrl.input.down(Btn.a);
      bool ballVisible() =>
          tester.widgetList<FxSpriteView>(find.byType(FxSpriteView)).any(
                (w) => w.name.startsWith('sphere_poke'),
              );
      var captured = false;
      for (var i = 0; i < 800; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (ballVisible()) {
          captured = true;
          break;
        }
      }
      expect(captured, isTrue, reason: 'Pokébola da captura apareceu');
      await _settleImages(tester);
      await expectLater(
        find.byKey(_goldenKey),
        matchesGoldenFile('goldens/battle/v4_captura_$tag.png'),
      );
    });

    testWidgets('golden batalha evolução em $tag', (tester) async {
      _installComparator(tester);
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      final player = Creature.create('charmander', 16);
      final enemy = Creature.create('pidgey', 4);
      final evolved = Creature.create('charmeleon', 16);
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
        ],
      );
      await _warmBattleAssets(tester);
      await _pumpBattle(tester, ctrl, battle, mode, animations: true);
      await _precacheBattleAssets(tester);
      await _precacheSpecies(
        tester,
        const ['charmeleon'],
        tester.element(find.byType(BattleOverlay)),
      );
      var sawBoth = false;
      var captured = false;
      for (var i = 0; i < 3000; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final sprites = find.byType(CreatureSprite).evaluate().length;
        if (sprites >= 2) sawBoth = true;
        final images = find.byType(PixelImage).evaluate().length;
        final silhouette = images > sprites;
        if (sawBoth && sprites == 1 && silhouette) {
          await _pumpFrames(tester, 6);
          await _settleImages(tester);
          captured = true;
          break;
        }
      }
      expect(captured, isTrue, reason: 'silhueta de evolução apareceu');
      await expectLater(
        find.byKey(_goldenKey),
        matchesGoldenFile('goldens/battle/v4_evolucao_$tag.png'),
      );
    });

    testWidgets('golden Pokédex em $tag', (tester) async {
      _installComparator(tester);
      tester.view
        ..physicalSize = const Size(160, 144)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      final ids = ['bulbasaur', 'ivysaur', 'venusaur', 'charmander', 'pidgey'];
      ctrl.state.dexSeen.addAll(ids);
      ctrl.state.dexCaught.addAll(['charmander', 'pidgey']);
      await _warmBattleAssets(tester);
      await tester.pumpWidget(_framed(
        mode,
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: ColoredBox(
            color: Gb.bg,
            child: DexOverlay(ctrl: ctrl),
          ),
        ),
      ));
      await tester.pump();
      final context = tester.element(find.byType(DexOverlay));
      await _precacheSpecies(tester, ids, context);
      for (var i = 0; i < 3; i++) {
        ctrl.input.down(Btn.down);
        await tester.pump();
      }
      ctrl.input.down(Btn.a);
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await tester.pump();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(_goldenKey),
        matchesGoldenFile('goldens/battle/v4_pokedex_$tag.png'),
      );
    });
  }
  test('batalha COR clara com orçamento de verde <25% (Charmander x Pidgey)',
      () async {
    final wild = await _pngStats('test/goldens/battle/v4_selvagem_cor.png');
    expect(wild.w, 540);
    expect(wild.h, 780);
    expect(wild.green, lessThan(0.25),
        reason: 'verde ${(wild.green * 100).toStringAsFixed(1)}%');
    expect(wild.luma, greaterThan(200), reason: 'fundo deve ser claro');
    for (final scenario in const [
      'selvagem',
      'treinador',
      'lider',
      'campeao',
      'captura',
      'evolucao',
      'pokedex',
    ]) {
      final stats =
          await _pngStats('test/goldens/battle/v4_${scenario}_cor.png');
      expect(stats.green, lessThan(0.25),
          reason: '$scenario: verde '
              '${(stats.green * 100).toStringAsFixed(1)}%');
    }
  });
}
