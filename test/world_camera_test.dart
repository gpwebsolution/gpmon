import 'package:flame/components.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/options.dart';
import 'package:gpmon/game/world_game.dart';

final _sizes = <Vector2>[
  Vector2(540, 780),
  Vector2(393, 524),
  Vector2(873, 393),
];

const _maps = <String>[
  'reds_house_2f',
  'viridian_pokecenter',
  'pallet_town',
  'viridian_gym',
  'route_1',
];

/// No modo PADRÃO o `GameWidget` recebe uma caixa 10:9; o modo AMPLA ocupa a
/// tela inteira. A câmera é testada no tamanho efetivo da área.
Vector2 _gameArea(GameController ctrl, Vector2 screen) {
  if (ctrl.screenMode == screenModeWide) return screen;
  const ratio = 160 / 144;
  if (screen.x / screen.y > ratio) {
    return Vector2(screen.y * ratio, screen.y);
  }
  return Vector2(screen.x, screen.x / ratio);
}

/// Monta o mundo pelo mesmo ciclo que o Flutter usa (resize antes do load)
/// sem depender do `GameWidget`, cujo ticker não resolve o `onLoad` no teste.
Future<RpgGame> _loadWorld(
  WidgetTester tester,
  GameController ctrl,
  String mapId,
  Vector2 size,
) async {
  final map = Maps.get(mapId);
  ctrl.state
    ..mapId = mapId
    ..x = map.width ~/ 2
    ..y = map.height ~/ 2
    ..flags.add('intro');

  final game = RpgGame(ctrl);
  ctrl.game = game;
  game.overlays.addEntry('hint', (_, __) => const SizedBox.shrink());
  game.onGameResize(_gameArea(ctrl, size));
  await tester.runAsync(game.onLoad);
  await tester.pump();

  return game;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
  });

  for (final size in _sizes) {
    for (final mapId in _maps) {
      testWidgets(
          'câmera enquadra $mapId em ${size.x.toInt()}x${size.y.toInt()}',
          (tester) async {
        final ctrl = GameController();
        addTearDown(ctrl.dispose);
        final game = await _loadWorld(tester, ctrl, mapId, size);

        final map = Maps.get(mapId);
        final view = game.camera.visibleWorldRect;
        expect(view.width, greaterThan(0));
        expect(view.height, greaterThan(0));

        final cam = game.camera.viewfinder.position;

        // Mapas menores que a visão precisam ficar centralizados. A origem
        // (0,0) do mapa nunca deve cair no centro da área jogável.
        if (map.width * 16 <= view.width) {
          expect(cam.x, closeTo(map.width * 8.0, 0.01),
              reason: 'eixo X deveria centralizar $mapId');
        }
        if (map.height * 16 <= view.height) {
          expect(cam.y, closeTo(map.height * 8.0, 0.01),
              reason: 'eixo Y deveria centralizar $mapId');
        }

        // O jogador precisa estar sempre dentro da área visível.
        game.syncState();
        final player = Offset(ctrl.state.x * 16.0 + 8, ctrl.state.y * 16.0 + 8);
        expect(
          view.contains(player),
          isTrue,
          reason: 'jogador $player fora da câmera $view em $mapId',
        );
      });
    }
  }
}
