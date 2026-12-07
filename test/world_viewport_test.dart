import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/world_game.dart';

void main() {
  test('mundo preenche retrato e paisagem revelando mais cenário', () {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    final game = RpgGame(ctrl);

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
