import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/world/day_cycle.dart';
import 'package:gpmon/game/world/weather.dart';
import 'package:gpmon/ui/battle/battle_climate.dart';
import 'package:gpmon/ui/battle/battle_viewport.dart';
import 'package:gpmon/ui/battle_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/hud.dart';
import 'package:gpmon/ui/fx/move_anims.dart';

String _pngSize(String path) {
  final data = File(path).readAsBytesSync();
  final view = ByteData.sublistView(data);
  return '${view.getUint32(16)}x${view.getUint32(20)}';
}

Battle _battle(GameController ctrl) {
  ctrl.state.options['battleAnimations'] = false;
  ctrl.state.options['textSpeed'] = 'fast';
  ctrl.state.team.add(Creature.create('bulbasaur', 8));
  return Battle(
    playerTeam: ctrl.state.team,
    enemyTeam: [Creature.create('caterpie', 4)],
    state: ctrl.state,
    isTrainer: false,
    rng: Random(7),
  );
}

void main() {
  test('clima e fase do dia da batalha têm fallback seguro', () {
    expect(battleWeatherKind('rain'), WeatherKind.rain);
    expect(battleWeatherKind('STORM'), WeatherKind.rain);
    expect(battleWeatherKind('snow'), WeatherKind.snow);
    expect(battleWeatherKind('none'), WeatherKind.none);
    expect(battleWeatherKind('granizo'), WeatherKind.none);
    expect(battleDayPhaseKind('dawn'), DayPhase.dawn);
    expect(battleDayPhaseKind('dusk'), DayPhase.dusk);
    expect(battleDayPhaseKind('night'), DayPhase.night);
    expect(battleDayPhaseKind('day'), DayPhase.day);
    expect(battleDayPhaseKind('???'), DayPhase.day);
  });

  test('battleBgAsset cobre os contextos e cai em grama', () {
    expect(battleBgAsset('grass'), 'assets/images/battle_bg_grass.png');
    expect(battleBgAsset('water'), 'assets/images/battle_bg_water.png');
    expect(battleBgAsset('cave'), 'assets/images/battle_bg_cave.png');
    expect(battleBgAsset('gym'), 'assets/images/battle_bg_gym.png');
    expect(battleBgAsset('desconhecido'), 'assets/images/battle_bg_grass.png');
  });

  test('battleBgTallAsset cobre os contextos e cai em grama', () {
    expect(
        battleBgTallAsset('grass'), 'assets/images/battle_bg_grass_tall.png');
    expect(
        battleBgTallAsset('water'), 'assets/images/battle_bg_water_tall.png');
    expect(battleBgTallAsset('cave'), 'assets/images/battle_bg_cave_tall.png');
    expect(battleBgTallAsset('gym'), 'assets/images/battle_bg_gym_tall.png');
    expect(battleBgTallAsset('x'), 'assets/images/battle_bg_grass_tall.png');
  });

  test('fundos wide 160×144 e tall 160×224 existem', () {
    for (final theme in ['grass', 'water', 'cave', 'gym']) {
      expect(_pngSize('assets/images/battle_bg_$theme.png'), '160x144',
          reason: theme);
      expect(_pngSize('assets/images/battle_bg_${theme}_tall.png'), '160x224',
          reason: '${theme}_tall');
    }
  });

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await FxAtlas.load();
    await PixelFont.load();
    await MoveAnims.load();
  });

  testWidgets('batalha noturna com neve desenha clima sem exceções',
      (tester) async {
    final ctrl = GameController();
    ctrl.state.team.add(Creature.create('bulbasaur', 8));
    final b = Battle(
      playerTeam: ctrl.state.team,
      enemyTeam: [Creature.create('caterpie', 4)],
      state: ctrl.state,
      battleWeather: 'snow',
      battleDayPhase: 'night',
      rng: Random(3),
    );
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: BattleOverlay(ctrl: ctrl, battle: b))),
    );
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
    expect(find.byType(BattleClimateOverlay), findsNWidgets(2));
  });

  testWidgets('batalha preenche a largura disponível da tela', (tester) async {
    const size = Size(393, 700);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final ctrl = GameController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BattleOverlay(ctrl: ctrl, battle: _battle(ctrl))),
      ),
    );
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final frame = tester.getRect(find.byKey(const Key('battle-frame')));
    expect(frame.left, closeTo(0, 0.5));
    expect(frame.right, closeTo(size.width, 0.5));
    expect(frame.width, closeTo(size.width, 0.5),
        reason: 'a moldura da batalha deve ocupar a largura disponível');
    expect(tester.takeException(), isNull);
  });

  for (final size in const [
    Size(360, 800),
    Size(800, 360),
    Size(1280, 720),
  ]) {
    testWidgets(
      'batalha imersiva sem overflow em ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final ctrl = GameController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
                body: BattleOverlay(ctrl: ctrl, battle: _battle(ctrl))),
          ),
        );
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(tester.takeException(), isNull);
        expect(find.byType(BattleViewport), findsOneWidget);
        expect(find.byType(BattleOverlay), findsOneWidget);
      },
    );
  }
}
