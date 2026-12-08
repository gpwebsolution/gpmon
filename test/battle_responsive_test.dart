import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/battle_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/hud.dart';
import 'package:gpmon/ui/fx/move_anims.dart';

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
    ctrl.state.team.add(Creature.create('brasito', 8));
  }
  return Battle(
    playerTeam: ctrl.state.team,
    enemyTeam: [Creature.create('folhinha', 4)],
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

Future<bool> _advanceToMain(WidgetTester tester, String label) async {
  for (var i = 0; i < 1400; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (i % 8 == 0 && find.text(label).evaluate().isNotEmpty) return true;
  }
  return false;
}

Future<void> _pumps(WidgetTester tester, int frames) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await FxAtlas.load();
    await PixelFont.load();
    await MoveAnims.load();
  });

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

          final fight = Data.string('battle_fight', 'LUTAR');
          expect(await _advanceToMain(tester, fight), isTrue,
              reason: 'menu principal não apareceu ($tag)');
          expect(tester.takeException(), isNull);

          // Nada deve sair do frame.
          final rect = tester.getRect(find.byType(BattleOverlay));
          expect(rect.left, greaterThanOrEqualTo(-0.01));
          expect(rect.top, greaterThanOrEqualTo(-0.01));
          expect(rect.right, lessThanOrEqualTo(size.width + 0.01));
          expect(rect.bottom, lessThanOrEqualTo(size.height + 0.01));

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

          // CRIATURA (troca).
          ctrl.input.down(Btn.right);
          ctrl.input.down(Btn.a);
          await _pumps(tester, 20);
          expect(tester.takeException(), isNull, reason: 'time ($tag)');
          ctrl.input.down(Btn.b);
          await _pumps(tester, 20);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  for (final size in _sizes) {
    testWidgets(
        'treinador e líder sem overflow '
        '(${size.width.toInt()}x${size.height.toInt()})', (tester) async {
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      addTearDown(tester.view.reset);
      final battle = _battle(ctrl,
          trainer: true, sprite: 'trainer_leader', name: 'Líder Maré');
      await _pump(tester, battle, ctrl, size, 1.0, 'pt');
      await _pumps(tester, 900);
      expect(tester.takeException(), isNull);
      expect(find.byType(BattleOverlay), findsOneWidget);
    });
  }
}
