import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/volatile_gen1.dart';

void main() {
  group('Leech Seed', () {
    test('drena 1/8 do HP máximo, mínimo 1', () {
      expect(VolatileGen1.leechSeedDamage(100), 12);
      expect(VolatileGen1.leechSeedDamage(80), 10);
      expect(VolatileGen1.leechSeedDamage(7), 1);
      expect(VolatileGen1.leechSeedDamage(1), 1);
    });
  });

  group('Substitute', () {
    test('custa 1/4 do HP máximo, mínimo 1', () {
      expect(VolatileGen1.substituteCost(100), 25);
      expect(VolatileGen1.substituteCost(4), 1);
      expect(VolatileGen1.substituteCost(3), 1);
    });

    test('só pode ser usado com mais de 1/4 do HP', () {
      expect(VolatileGen1.canSubstitute(hp: 26, maxHp: 100), isTrue);
      expect(VolatileGen1.canSubstitute(hp: 25, maxHp: 100), isFalse);
      expect(VolatileGen1.canSubstitute(hp: 1, maxHp: 4), isFalse);
    });
  });

  group('Reflect / Light Screen', () {
    test('corta o dano pela metade com mínimo 1', () {
      expect(VolatileGen1.screenDamage(100), 50);
      expect(VolatileGen1.screenDamage(3), 1);
      expect(VolatileGen1.screenDamage(1), 1);
    });
  });

  group('Focus Energy (bug B-02)', () {
    test('divide o limiar de crítico por 4', () {
      expect(VolatileGen1.focusEnergyCritThreshold(22), 5);
      expect(VolatileGen1.focusEnergyCritThreshold(3), 0);
    });
  });

  group('Wrap / Bind / Fire Spin / Clamp', () {
    test('dura 2 a 5 turnos (37,5/37,5/12,5/12,5)', () {
      expect(VolatileGen1.trapTurns(0), 2);
      expect(VolatileGen1.trapTurns(2), 2);
      expect(VolatileGen1.trapTurns(3), 3);
      expect(VolatileGen1.trapTurns(5), 3);
      expect(VolatileGen1.trapTurns(6), 4);
      expect(VolatileGen1.trapTurns(7), 5);
      expect(VolatileGen1.trapTurns(8), 2);
    });
  });

  group('Disable', () {
    test('dura de 1 a 7 turnos', () {
      expect(VolatileGen1.disableTurns(0), 1);
      expect(VolatileGen1.disableTurns(6), 7);
      expect(VolatileGen1.disableTurns(7), 1);
    });

    test('sorteia apenas golpes utilizáveis', () {
      expect(
        VolatileGen1.pickDisableTarget(usable: [false, true, true], roll: 0),
        1,
      );
      expect(
        VolatileGen1.pickDisableTarget(usable: [false, true, true], roll: 1),
        2,
      );
      expect(
        VolatileGen1.pickDisableTarget(usable: [false, false], roll: 0),
        isNull,
      );
    });
  });
}
