import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/stat_stages.dart';

void main() {
  test('tabela fixa de estágios da Gen 1', () {
    const expected = {
      -6: 25,
      -5: 28,
      -4: 33,
      -3: 40,
      -2: 50,
      -1: 66,
      0: 100,
      1: 150,
      2: 200,
      3: 250,
      4: 300,
      5: 350,
      6: 400,
    };
    expected.forEach((stage, value) {
      expect(StatStages.apply(100, stage), value, reason: 'estágio $stage');
    });
  });

  test('estágios fora do intervalo são limitados a -6..+6', () {
    expect(StatStages.apply(100, -99), 25);
    expect(StatStages.apply(100, 99), 400);
  });

  test('precisão usa a mesma tabela, com evasão refletida', () {
    expect(StatStages.accuracyAfterStages(100, 0, 0), 100);
    expect(StatStages.accuracyAfterStages(100, 1, 0), 150);
    expect(StatStages.accuracyAfterStages(100, 0, 1), 66);
    expect(StatStages.accuracyAfterStages(100, 1, 1), 99);
    expect(StatStages.accuracyAfterStages(1, -6, 6), 1);
    expect(StatStages.accuracyAfterStages(255, 6, -6), 255);
  });
}
