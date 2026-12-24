import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/battle_overlay.dart';
import 'package:gpmon/ui/battle/trainer_vs.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/red_font.dart';
import 'package:gpmon/ui/fx/move_anims.dart';
import 'package:gpmon/ui/fx/palette_image.dart';
import 'package:gpmon/ui/fx/phase5_palettes.dart';

Future<void> _pumpBattle(WidgetTester tester, Battle b) async {
  await tester.pumpWidget(
    MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: BattleOverlay(ctrl: _ctrl!, battle: b))),
  );
  for (var i = 0; i < 600; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

GameController? _ctrl;

Battle _battle(GameController ctrl, {bool trainer = false}) {
  ctrl.state.options['battleAnimations'] = false;
  ctrl.state.options['textSpeed'] = 'fast';
  ctrl.state.team.add(Creature.create('bulbasaur', 8));
  return Battle(
    playerTeam: ctrl.state.team,
    enemyTeam: [Creature.create('caterpie', 4)],
    state: ctrl.state,
    isTrainer: trainer,
    trainerName: trainer ? 'Caio' : '',
    trainerSprite: trainer ? 'trainer_youngster' : '',
    rng: Random(7),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await FxAtlas.load();
    await RedFont.load();
    await MoveAnims.load();
  });

  testWidgets('intro de treinador roda sem exceções', (tester) async {
    _ctrl = GameController();
    await _pumpBattle(tester, _battle(_ctrl!, trainer: true));
    expect(tester.takeException(), isNull);
    expect(find.byType(BattleOverlay), findsOneWidget);
  });

  testWidgets('golpe com animações declarativas roda sem exceções',
      (tester) async {
    _ctrl = GameController();
    final b = _battle(_ctrl!);
    b.state.options['battleAnimations'] = true;
    b.player.moves = [
      MoveSlot('ember', Data.moves['ember']!.pp),
    ];
    await tester.pumpWidget(
      MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(body: BattleOverlay(ctrl: _ctrl!, battle: b))),
    );
    for (var i = 0; i < 400; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    _ctrl!.input.down(Btn.a);
    await tester.pump(const Duration(milliseconds: 32));
    _ctrl!.input.down(Btn.a);
    for (var i = 0; i < 600; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('intro selvagem roda sem exceções', (tester) async {
    _ctrl = GameController();
    await _pumpBattle(tester, _battle(_ctrl!));
    expect(tester.takeException(), isNull);
    expect(find.byType(BattleOverlay), findsOneWidget);
  });

  testWidgets('tela de VS usa o retrato nativo quando disponível',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: TrainerVsBar(
            name: 'BROCK',
            sprite: '',
            portrait: 'assets/images/trainers/034.png',
          ),
        ),
      ),
    );
    await tester.pump();
    final portraits = tester
        .widgetList<PaletteImage>(find.byType(PaletteImage))
        .where((w) => w.asset == 'assets/images/trainers/034.png')
        .toList();
    expect(portraits, hasLength(1));
    expect(portraits.single.palette, Phase5Palettes.mew);
    final images = tester.widgetList<Image>(find.byType(Image));
    final assetNames = [
      for (final image in images)
        if (image.image is AssetImage) (image.image as AssetImage).assetName,
    ];
    expect(assetNames, isNot(contains('assets/images/trainers/034.png')));
  });
}
