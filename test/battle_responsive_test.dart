import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/battle/battle_viewport.dart';
import 'package:gpmon/ui/battle_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/move_anims.dart';
import 'package:gpmon/ui/fx/palette_image.dart';
import 'package:gpmon/ui/fx/red_font.dart';

/// Comparador com pequena tolerância para elementos animados (seta piscante e
/// idle das criaturas) no golden.
class _BattleGoldenComparator extends LocalFileComparator {
  _BattleGoldenComparator(super.testFile);

  static const double _tolerance = 0.005;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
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

const _sizes = <Size>[
  Size(540, 780),
  Size(393, 524),
  Size(873, 393),
];

const _scales = <double>[1.0, 1.5];
const _langs = <String>['pt', 'en'];

Battle _battle(
  GameController ctrl, {
  bool trainer = false,
  String sprite = '',
  String name = '',
}) {
  ctrl.state.options['battleAnimations'] = false;
  ctrl.state.options['textSpeed'] = 'fast';
  if (ctrl.state.team.isEmpty) {
    ctrl.state.team.add(Creature.create('charmander', 8));
  }
  return Battle(
    playerTeam: ctrl.state.team,
    enemyTeam: [Creature.create('pidgey', 4)],
    state: ctrl.state,
    isTrainer: trainer,
    trainerName: name,
    trainerSprite: sprite,
    rng: Random(7),
  );
}

Future<void> _pump(WidgetTester tester, Battle battle, GameController ctrl,
    Size size, double scale, String lang) async {
  Data.language = lang;
  ctrl.state.options['language'] = lang;
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(scale),
        ),
        child: Scaffold(body: BattleOverlay(ctrl: ctrl, battle: battle)),
      ),
    ),
  );
}

Future<bool> _advanceToMain(WidgetTester tester) async {
  for (var i = 0; i < 1400; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (i % 8 == 0 &&
        find.byKey(const Key('battle-main-menu')).evaluate().isNotEmpty) {
      return true;
    }
  }
  return false;
}

Future<void> _pumps(WidgetTester tester, int frames) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void _expectInside(WidgetTester tester, Size size, String tag) {
  final frame = tester.getRect(find.byKey(const Key('battle-frame')));
  expect(frame.left, greaterThanOrEqualTo(-0.01), reason: 'frame esq ($tag)');
  expect(frame.top, greaterThanOrEqualTo(-0.01), reason: 'frame topo ($tag)');
  expect(frame.right, lessThanOrEqualTo(size.width + 0.01),
      reason: 'frame dir ($tag)');
  expect(frame.bottom, lessThanOrEqualTo(size.height + 0.01),
      reason: 'frame baixo ($tag)');
}

Future<void> _exerciseMenus(
    WidgetTester tester, GameController ctrl, Size size, String tag) async {
  expect(await _advanceToMain(tester), isTrue,
      reason: 'menu principal não apareceu ($tag)');
  expect(tester.takeException(), isNull, reason: 'menu ($tag)');
  _expectInside(tester, size, tag);

  // LUTAR -> lista de golpes.
  ctrl.input.down(Btn.a);
  await _pumps(tester, 20);
  expect(tester.takeException(), isNull, reason: 'golpes ($tag)');
  ctrl.input.down(Btn.b);
  await _pumps(tester, 20);

  // MOCHILA.
  ctrl.input.down(Btn.down);
  ctrl.input.down(Btn.a);
  await _pumps(tester, 20);
  expect(tester.takeException(), isNull, reason: 'mochila ($tag)');
  ctrl.input.down(Btn.b);
  await _pumps(tester, 20);

  // PKMN (troca).
  ctrl.input.down(Btn.right);
  ctrl.input.down(Btn.a);
  await _pumps(tester, 20);
  expect(tester.takeException(), isNull, reason: 'time ($tag)');
  ctrl.input.down(Btn.b);
  await _pumps(tester, 20);
  expect(tester.takeException(), isNull, reason: 'fim dos menus ($tag)');
}

Future<void> _precacheBattle(WidgetTester tester) async {
  final context = tester.element(find.byType(BattleOverlay));
  final assets = <String>{
    battleBgAsset('grass'),
    battleBgTallAsset('grass'),
    if (Data.species['charmander'] != null)
      Data.species['charmander']!.backAsset,
    if (Data.species['pidgey'] != null) Data.species['pidgey']!.frontAsset,
  };
  await tester.runAsync(() async {
    for (final asset in assets) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pump();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await FxAtlas.load();
    await RedFont.load();
    await MoveAnims.load();
  });
  setUp(PaletteImageCache.clear);

  for (final size in _sizes) {
    for (final scale in _scales) {
      for (final lang in _langs) {
        final tag = '${size.width.toInt()}x${size.height.toInt()} '
            'x$scale $lang';
        testWidgets('selvagem e menus sem overflow ($tag)', (tester) async {
          final ctrl = GameController();
          addTearDown(ctrl.dispose);
          addTearDown(tester.view.reset);
          final battle = _battle(ctrl);
          await _pump(tester, battle, ctrl, size, scale, lang);
          await _exerciseMenus(tester, ctrl, size, 'selvagem $tag');
        });
      }
    }
  }

  for (final size in _sizes) {
    for (final scale in _scales) {
      for (final lang in _langs) {
        final tag = '${size.width.toInt()}x${size.height.toInt()} '
            'x$scale $lang';
        for (final kind in const ['treinador', 'líder']) {
          testWidgets('$kind sem overflow ($tag)', (tester) async {
            final ctrl = GameController();
            addTearDown(ctrl.dispose);
            addTearDown(tester.view.reset);
            final sprite = kind == 'líder' ? 'trainer_leader' : 'trainer_rival';
            final battle = _battle(ctrl,
                trainer: true, sprite: sprite, name: 'Treinador Teste');
            await _pump(tester, battle, ctrl, size, scale, lang);
            await _exerciseMenus(tester, ctrl, size, '$kind $tag');
          });
        }
      }
    }
  }

  testWidgets('menus de batalha usam fonte bitmap e expõem rótulos',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    addTearDown(tester.view.reset);
    await _pump(tester, _battle(ctrl), ctrl, const Size(393, 524), 1.0, 'pt');
    expect(await _advanceToMain(tester), isTrue);
    final labels = [
      Data.string('battle_fight', 'LUTAR'),
      Data.string('battle_creature', 'CRIATURA'),
      Data.string('battle_bag', 'MOCHILA'),
    ];
    for (final label in labels) {
      expect(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == label,
        ),
        findsWidgets,
        reason: label,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is Text && w.data == label && (w.style?.fontSize ?? 0) != 1,
        ),
        findsNothing,
        reason: '$label é bitmap',
      );
    }
    expect(Data.string('battle_creature'), 'PKMN');
    expect(
      find.byWidgetPredicate(
        (w) => w is FxSpriteView && w.name == 'hud_level',
      ),
      findsNWidgets(2),
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is RedText && w.text.endsWith('HP:'),
      ),
      findsNWidgets(2),
    );
  });

  for (final size in _sizes) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets(
        'golden da batalha (${size.width.toInt()}x'
        '${size.height.toInt()})', (tester) async {
      final previous = goldenFileComparator;
      goldenFileComparator = _BattleGoldenComparator(
        Uri.parse('test/battle_responsive_test.dart'),
      );
      addTearDown(() => goldenFileComparator = previous);
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      addTearDown(tester.view.reset);
      final battle = _battle(ctrl);
      await tester.runAsync(() async {
        final charmander = Data.species['charmander'];
        if (charmander != null && charmander.palette != null) {
          await PaletteImageCache.imageFor(
              charmander.backAsset, charmander.palette!);
        }
        final pidgey = Data.species['pidgey'];
        if (pidgey != null && pidgey.palette != null) {
          await PaletteImageCache.imageFor(pidgey.frontAsset, pidgey.palette!);
        }
      });
      await _pump(tester, battle, ctrl, size, 1.0, 'pt');
      await _precacheBattle(tester);
      expect(await _advanceToMain(tester), isTrue);
      // Espera o zoom de materialização terminar para capturar a cena estável.
      await _pumps(tester, 120);
      await tester.runAsync(() async {
        for (final sprite
            in tester.widgetList<PaletteImage>(find.byType(PaletteImage))) {
          await PaletteImageCache.imageFor(sprite.asset, sprite.palette);
        }
      });
      await tester.pump();
      await expectLater(
        find.byKey(const Key('battle-frame')),
        matchesGoldenFile('goldens/battle/${tag.replaceAll('x', '_')}.png'),
      );
    }, skip: !Platform.isLinux);
  }
}
