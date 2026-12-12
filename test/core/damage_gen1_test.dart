import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/damage_gen1.dart';
import 'package:gpmon/core/rng.dart';
import 'package:gpmon/core/type_chart.dart';

DamageResult _calc({
  int level = 50,
  int power = 80,
  int attack = 100,
  int defense = 100,
  PokemonType moveType = PokemonType.normal,
  List<PokemonType> attackerTypes = const [PokemonType.normal],
  List<PokemonType> defenderTypes = const [PokemonType.normal],
  bool critical = false,
  bool burned = false,
  int attackStage = 0,
  int defenseStage = 0,
}) =>
    DamageGen1.calculate(
      level: level,
      power: power,
      attack: attack,
      defense: defense,
      moveType: moveType,
      attackerTypes: attackerTypes,
      defenderTypes: defenderTypes,
      rng: FixedGameRng([38]), // 217 + 38 = 255 (rolagem máxima)
      critical: critical,
      burned: burned,
      attackerAttackStage: attackStage,
      defenderDefenseStage: defenseStage,
    );

void main() {
  test('dano básico com STAB (rolagem máxima)', () {
    final result = _calc();
    expect(result.damage, 55); // base 37 + STAB 18
    expect(result.stab, isTrue);
    expect(result.critical, isFalse);
  });

  test('sem STAB', () {
    final result = _calc(attackerTypes: const [PokemonType.fire]);
    expect(result.damage, 37);
    expect(result.stab, isFalse);
  });

  test('supereficaz dobra o dano', () {
    final result = _calc(
      moveType: PokemonType.water,
      attackerTypes: const [PokemonType.water],
      defenderTypes: const [PokemonType.fire],
    );
    expect(result.damage, 110);
    expect(result.typeFactorScaled, 20);
  });

  test('imunidade zera e marca erro (Normal × Fantasma)', () {
    final result = _calc(
      attackerTypes: const [PokemonType.fire],
      defenderTypes: const [PokemonType.ghost],
    );
    expect(result.damage, 0);
    expect(result.immunityMiss, isTrue);
  });

  test('queimadura reduz o Ataque físico à metade', () {
    final result = _calc(
      attackerTypes: const [PokemonType.fire],
      burned: true,
    );
    expect(result.damage, 19);
  });

  test('crítico dobra o nível e ignora estágios/queimadura', () {
    final result = _calc(
      attackerTypes: const [PokemonType.fire],
      critical: true,
      burned: true,
      attackStage: -6,
      defenseStage: 6,
    );
    expect(result.damage, 69);
    expect(result.critical, isTrue);
  });

  test('estágios -6/+6 reduzem o dano (não-crítico)', () {
    final result = _calc(
      attackerTypes: const [PokemonType.fire],
      attackStage: -6,
      defenseStage: 6,
    );
    expect(result.damage, 4);
  });

  test('limiar de crítico usa Velocidade base e alto crítico ×8', () {
    expect(
      DamageGen1.isCritical(
        baseSpeed: 100,
        highCritMove: false,
        rng: FixedGameRng([49]),
      ),
      isTrue,
    );
    expect(
      DamageGen1.isCritical(
        baseSpeed: 100,
        highCritMove: false,
        rng: FixedGameRng([50]),
      ),
      isFalse,
    );
    expect(
      DamageGen1.isCritical(
        baseSpeed: 100,
        highCritMove: true,
        rng: FixedGameRng([254]),
      ),
      isTrue,
    );
    expect(
      DamageGen1.isCritical(
        baseSpeed: 100,
        highCritMove: true,
        rng: FixedGameRng([255]),
      ),
      isFalse,
    );
  });

  test('rolagem de dano fica em 217..255 do valor base', () {
    final low = DamageGen1.calculate(
      level: 50,
      power: 80,
      attack: 100,
      defense: 100,
      moveType: PokemonType.normal,
      attackerTypes: const [PokemonType.fire],
      defenderTypes: const [PokemonType.normal],
      rng: FixedGameRng([0]), // 217
    );
    expect(low.damage, 37 * 217 ~/ 255);

    final high = _calc(attackerTypes: const [PokemonType.fire]);
    expect(high.damage, 37);
  });
}
