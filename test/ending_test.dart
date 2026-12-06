import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/controller.dart';

void main() {
  test('hall da fama e créditos abrem e fecham na pilha de telas', () {
    final ctrl = GameController();
    expect(ctrl.endingOpen, isFalse);
    ctrl.openEnding();
    expect(ctrl.endingOpen, isTrue);
    expect(ctrl.screens.top, AppScreen.hallOfFame);
    ctrl.showCredits();
    expect(ctrl.screens.top, AppScreen.credits);
    ctrl.closeEnding();
    expect(ctrl.endingOpen, isFalse);
    expect(ctrl.screens.top, AppScreen.title);
  });
}
