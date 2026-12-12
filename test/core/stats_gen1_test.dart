import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/stats_gen1.dart';

void main() {
  test('DV de HP usa os bits menos significativos', () {
    expect(const Dvs(attack: 0, defense: 0, speed: 0, special: 0).hp, 0);
    expect(const Dvs(attack: 1, defense: 0, speed: 0, special: 0).hp, 8);
    expect(const Dvs(attack: 0, defense: 1, speed: 0, special: 0).hp, 4);
    expect(const Dvs(attack: 0, defense: 0, speed: 1, special: 0).hp, 2);
    expect(const Dvs(attack: 0, defense: 0, speed: 0, special: 1).hp, 1);
    expect(const Dvs(attack: 15, defense: 15, speed: 15, special: 15).hp, 15);
  });

  test('DVs de treinador conferem com as constantes do pokered', () {
    expect(Dvs.trainer.attack, 9);
    expect(Dvs.trainer.defense, 8);
    expect(Dvs.trainer.speed, 8);
    expect(Dvs.trainer.special, 8);
  });

  test('fórmula de HP e demais stats', () {
    // Bulbasaur: base HP 45, Atk 49. DV 0, sem Stat Exp, nível 5.
    expect(
      StatsGen1.hp(base: 45, dv: 0, statExp: 0, level: 5),
      (45 + 0) * 2 * 5 ~/ 100 + 5 + 10,
    );
    expect(
      StatsGen1.other(base: 49, dv: 0, statExp: 0, level: 5),
      (49 + 0) * 2 * 5 ~/ 100 + 5,
    );
    // DV 15 muda o termo.
    expect(
      StatsGen1.hp(base: 45, dv: 15, statExp: 0, level: 5),
      (45 + 15) * 2 * 5 ~/ 100 + 5 + 10,
    );
  });

  test('Stat Exp entra como floor(ceil(sqrt(exp)) / 4)', () {
    // sqrt(65535) ≈ 256 → termo 64.
    expect(
      StatsGen1.other(base: 100, dv: 0, statExp: 65535, level: 100),
      ((100 + 0) * 2 + 64) * 100 ~/ 100 + 5,
    );
    // Exp 16 → ceil(sqrt(16)) = 4 → termo 1.
    expect(
      StatsGen1.other(base: 100, dv: 0, statExp: 16, level: 100),
      ((100 + 0) * 2 + 1) * 100 ~/ 100 + 5,
    );
  });

  test('stats são limitados a 999', () {
    expect(
      StatsGen1.other(base: 500, dv: 15, statExp: 65535, level: 100),
      999,
    );
  });

  test('Stat Exp satura em 65535', () {
    final exp = const StatExp(attack: 65500).gain(
      attack: 100,
      defense: 0,
      speed: 0,
      special: 0,
    );
    expect(exp.attack, StatExp.max);
  });
}
