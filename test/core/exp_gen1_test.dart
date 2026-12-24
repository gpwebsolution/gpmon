import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/exp_gen1.dart';

void main() {
  test('as 6 curvas da Gen 1 (data/growth_rates.asm)', () {
    expect(ExpGen1.expForLevel(GrowthRate.mediumFast, 10), 1000);
    expect(ExpGen1.expForLevel(GrowthRate.fast, 10), 800);
    expect(ExpGen1.expForLevel(GrowthRate.slow, 10), 1250);
    expect(ExpGen1.expForLevel(GrowthRate.mediumSlow, 10), 560);
    expect(ExpGen1.expForLevel(GrowthRate.slightlyFast, 10), 1720);
    expect(ExpGen1.expForLevel(GrowthRate.slightlySlow, 10), 2680);
  });

  test('nível 1 exige 0 de exp', () {
    for (final growth in GrowthRate.values) {
      expect(ExpGen1.expForLevel(growth, 1), 0, reason: '$growth');
    }
  });

  test('valores no nível 100', () {
    expect(ExpGen1.expForLevel(GrowthRate.fast, 100), 800000);
    expect(ExpGen1.expForLevel(GrowthRate.mediumFast, 100), 1000000);
    expect(ExpGen1.expForLevel(GrowthRate.slow, 100), 1250000);
    expect(ExpGen1.expForLevel(GrowthRate.mediumSlow, 100), 1059860);
  });

  test('levelForExp é inverso de expForLevel', () {
    for (final growth in GrowthRate.values) {
      for (final level in [1, 2, 5, 10, 25, 50, 99, 100]) {
        final exp = ExpGen1.expForLevel(growth, level);
        expect(
          ExpGen1.levelForExp(growth, exp),
          level,
          reason: '$growth nível $level',
        );
      }
    }
  });

  test('exp ganha com bônus de treinador e divisão', () {
    expect(
      ExpGen1.expGain(baseExp: 64, defeatedLevel: 10, participants: 1),
      91,
    );
    expect(
      ExpGen1.expGain(
        baseExp: 64,
        defeatedLevel: 10,
        participants: 1,
        trainerBattle: true,
      ),
      136,
    );
    expect(
      ExpGen1.expGain(baseExp: 64, defeatedLevel: 10, participants: 2),
      45,
    );
  });
}
