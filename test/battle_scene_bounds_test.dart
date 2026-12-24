import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/battle_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/red_font.dart';
import 'package:gpmon/ui/fx/move_anims.dart';

const _sizes = <Size>[
  Size(360, 640),
  Size(393, 873),
  Size(540, 780),
  Size(873, 393),
  Size(1280, 800),
];

Battle _battle(GameController ctrl) {
  ctrl.state.options['battleAnimations'] = false;
  ctrl.state.options['textSpeed'] = 'fast';
  ctrl.state.team.add(Creature.create('bulbasaur', 8));
  return Battle(
    playerTeam: ctrl.state.team,
    enemyTeam: [Creature.create('caterpie', 4)],
    state: ctrl.state,
    rng: Random(7),
  );
}

Future<bool> _advanceToMain(WidgetTester tester) async {
  for (var i = 0; i < 900; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (i % 6 == 0 &&
        find.byKey(const Key('battle-main-menu')).evaluate().isNotEmpty) {
      return true;
    }
  }
  return false;
}

Rect _rect(WidgetTester tester, Key key) => tester.getRect(find.byKey(key));

void _inside(Rect outer, Rect inner, String tag) {
  expect(inner.left, greaterThanOrEqualTo(outer.left - 0.01), reason: tag);
  expect(inner.top, greaterThanOrEqualTo(outer.top - 0.01), reason: tag);
  expect(inner.right, lessThanOrEqualTo(outer.right + 0.01), reason: tag);
  expect(inner.bottom, lessThanOrEqualTo(outer.bottom + 0.01), reason: tag);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await FxAtlas.load();
    await RedFont.load();
    await MoveAnims.load();
  });

  for (final size in _sizes) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('cena, HUD, plataformas e menu dentro da tela ($tag)',
        (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home:
              Scaffold(body: BattleOverlay(ctrl: ctrl, battle: _battle(ctrl))),
        ),
      );
      expect(await _advanceToMain(tester), isTrue,
          reason: 'menu principal não apareceu ($tag)');
      // Deixa a transição/entrada e o zoom de materialização terminarem
      // antes de medir a cena.
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      final screen = Offset.zero & size;
      final frame = _rect(tester, const Key('battle-frame'));
      _inside(screen, frame, 'moldura ($tag)');

      final enemyPlatform = _rect(tester, const Key('battle-platform-enemy'));
      final playerPlatform = _rect(tester, const Key('battle-platform-player'));
      final enemyInfo = _rect(tester, const Key('battle-enemy-info'));
      final playerInfo = _rect(tester, const Key('battle-player-info'));
      final menu = _rect(tester, const Key('battle-main-menu'));

      for (final (name, r) in [
        ('plataforma inimiga', enemyPlatform),
        ('plataforma jogador', playerPlatform),
        ('HP inimigo', enemyInfo),
        ('HP jogador', playerInfo),
        ('menu', menu),
      ]) {
        _inside(frame, r, '$name dentro da cena ($tag)');
      }

      expect(enemyPlatform.overlaps(playerInfo), isFalse,
          reason: 'plataforma inimiga atrás do HP do jogador ($tag)');
      expect(playerPlatform.overlaps(playerInfo), isFalse,
          reason: 'plataforma do jogador atrás do HP do jogador ($tag)');
      expect(enemyPlatform.overlaps(enemyInfo), isFalse,
          reason: 'plataforma inimiga atrás do HP inimigo ($tag)');
      expect(enemyInfo.overlaps(playerInfo), isFalse,
          reason: 'caixas de HP sobrepostas ($tag)');
      expect(menu.overlaps(enemyInfo), isFalse,
          reason: 'menu sobre o HP inimigo ($tag)');
      expect(tester.takeException(), isNull, reason: tag);
    });
  }
}
