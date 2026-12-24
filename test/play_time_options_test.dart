import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/options.dart';

void main() {
  test('opções ambientais extras saem do save', () {
    final normalized = normalizeOptions({
      'dayNight': true,
      'weather': true,
      'shinyEnabled': true,
    });
    expect(normalized.containsKey('dayNight'), isFalse);
    expect(normalized.containsKey('weather'), isFalse);
    expect(normalized.containsKey('shinyEnabled'), isFalse);
  });

  test('controller acumula playTimeSeconds a partir de dt', () {
    final ctrl = GameController();
    final before = ctrl.state.playTimeSeconds;
    for (var i = 0; i < 30; i++) {
      ctrl.tickPlayTime(0.5);
    }
    expect(ctrl.state.playTimeSeconds, before + 15);
    ctrl.dispose();
  });
}
