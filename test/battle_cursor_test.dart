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

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await FxAtlas.load();
    await RedFont.load();
    await MoveAnims.load();
  });

  testWidgets('menu LUTAR fica estável 3 s: overlay, seleção e diálogo',
      (tester) async {
    final ctrl = GameController();
    ctrl.state.options['battleAnimations'] = false;
    ctrl.state.options['textSpeed'] = 'fast';
    ctrl.state.team.add(Creature.create('bulbasaur', 8));
    final battle = Battle(
      playerTeam: ctrl.state.team,
      enemyTeam: [Creature.create('caterpie', 4)],
      state: ctrl.state,
      isTrainer: false,
      trainerName: '',
      trainerSprite: '',
      rng: Random(7),
    );

    await tester.pumpWidget(
      MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(body: BattleOverlay(ctrl: ctrl, battle: battle))),
    );

    var reached = false;
    for (var i = 0; i < 1400; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (i % 8 == 0 &&
          find.byKey(const Key('battle-main-menu')).evaluate().isNotEmpty) {
        reached = true;
        break;
      }
    }
    expect(reached, isTrue, reason: 'não chegou ao menu LUTAR');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    final buildsBefore = BattleOverlay.debugBuilds;
    String selectedLabel() {
      final cursor = find.byKey(const Key('battle-menu-cursor'));
      expect(cursor, findsOneWidget);
      for (final element in find
          .ancestor(of: cursor, matching: find.byType(Semantics))
          .evaluate()) {
        final label = (element.widget as Semantics).properties.label;
        if (label != null && label.isNotEmpty) return label;
      }
      throw StateError('linha selecionada sem Semantics');
    }

    final selectedBefore = selectedLabel();
    final dialogueBefore = tester
        .widget<Semantics>(find.byKey(const Key('battle-dialogue')))
        .properties
        .label;
    expect(dialogueBefore, isNotNull);

    // 3 segundos sem input.
    for (var i = 0; i < 188; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(BattleOverlay.debugBuilds, buildsBefore,
        reason: 'cursor piscante não pode reconstruir o overlay inteiro');
    expect(find.byKey(const Key('battle-main-menu')), findsOneWidget);
    expect(selectedLabel(), selectedBefore,
        reason: 'opção selecionada não pode mudar sozinha');
    final dialogueAfter = tester
        .widget<Semantics>(find.byKey(const Key('battle-dialogue')))
        .properties
        .label;
    expect(dialogueAfter, dialogueBefore,
        reason: 'texto do diálogo não pode mudar sem evento de jogo');
    expect(tester.takeException(), isNull);
  });
}
