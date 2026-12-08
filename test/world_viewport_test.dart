import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/world_game.dart';

RpgGame _game(GameController ctrl) {
  final game = RpgGame(ctrl);
  ctrl.game = game;
  return game;
}

void main() {
  test('TELA=PADRÃO mantém a janela lógica 160x144 em retrato e paisagem', () {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    final game = _game(ctrl);

    for (final size in [Vector2(320, 288), Vector2(1600, 1440)]) {
      game.onGameResize(size);
      final view = game.camera.visibleWorldRect;
      expect(view.width, closeTo(160, 0.01));
      expect(view.height, closeTo(144, 0.01));
    }
    expect(ctrl.screenMode, 'default');
  });

  test('TELA=AMPLA revela mais cenário em retrato e paisagem', () {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.state.options['screenMode'] = 'wide';
    final game = _game(ctrl);

    game.onGameResize(Vector2(393, 524));
    final portrait = game.camera.visibleWorldRect;
    expect(portrait.width, closeTo(160, 0.01));
    expect(portrait.height, greaterThan(144));
    expect(game.camera.viewfinder.visibleGameSize?.x, 160);
    expect(game.camera.viewfinder.visibleGameSize?.y, 0);

    game.onGameResize(Vector2(873, 393));
    final landscape = game.camera.visibleWorldRect;
    expect(landscape.width, greaterThan(160));
    expect(landscape.height, closeTo(144, 0.01));
    expect(game.camera.viewfinder.visibleGameSize?.x, 0);
    expect(game.camera.viewfinder.visibleGameSize?.y, 144);
  });
}
