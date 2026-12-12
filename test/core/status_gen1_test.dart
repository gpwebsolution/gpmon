import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/rng.dart';
import 'package:gpmon/core/status_gen1.dart';
import 'package:gpmon/core/type_chart.dart';

void main() {
  const none = StatusState();

  group('StatusGen1', () {
    test('sono sorteia 1..7 e rejeita 0', () {
      expect(StatusGen1.rollSleepTurns(FixedGameRng([0, 0, 5])), 5);
    });

    test('veneno não afeta tipo Veneno', () {
      final rng = FixedGameRng([]);
      final result = StatusGen1.tryApply(
        target: none,
        incoming: StatusCondition.poison,
        moveType: PokemonType.poison,
        targetTypes: const [PokemonType.poison, PokemonType.flying],
        rng: rng,
      );
      expect(result.condition, StatusCondition.none);
    });

    test('veneno comum e tóxico aplicam contador', () {
      final common = StatusGen1.tryApply(
        target: none,
        incoming: StatusCondition.poison,
        moveType: PokemonType.poison,
        targetTypes: const [PokemonType.normal],
        rng: FixedGameRng([]),
      );
      expect(common.condition, StatusCondition.poison);
      expect(common.badlyPoisoned, isFalse);

      final toxic = StatusGen1.tryApply(
        target: none,
        incoming: StatusCondition.poison,
        moveType: PokemonType.poison,
        targetTypes: const [PokemonType.normal],
        rng: FixedGameRng([]),
        toxic: true,
      );
      expect(toxic.condition, StatusCondition.poison);
      expect(toxic.badlyPoisoned, isTrue);
      expect(toxic.toxicCounter, 0);
    });

    test('queimadura/paralisia por efeito secundário dependem do tipo do golpe',
        () {
      // Body Slam (Normal) não queima/paralisa um Normal.
      for (final status in [StatusCondition.burn, StatusCondition.paralysis]) {
        final blocked = StatusGen1.tryApply(
          target: none,
          incoming: status,
          moveType: PokemonType.normal,
          targetTypes: const [PokemonType.normal],
          rng: FixedGameRng([]),
        );
        expect(blocked.condition, StatusCondition.none);
      }
      // Mas um golpe Normal pode paralisar um Elétrico.
      final electric = StatusGen1.tryApply(
        target: none,
        incoming: StatusCondition.paralysis,
        moveType: PokemonType.normal,
        targetTypes: const [PokemonType.electric],
        rng: FixedGameRng([]),
      );
      expect(electric.condition, StatusCondition.paralysis);
      // Fogo não queima um tipo Fogo; queima Planta.
      expect(
        StatusGen1.tryApply(
          target: none,
          incoming: StatusCondition.burn,
          moveType: PokemonType.fire,
          targetTypes: const [PokemonType.fire],
          rng: FixedGameRng([]),
        ).condition,
        StatusCondition.none,
      );
      expect(
        StatusGen1.tryApply(
          target: none,
          incoming: StatusCondition.burn,
          moveType: PokemonType.fire,
          targetTypes: const [PokemonType.grass],
          rng: FixedGameRng([]),
        ).condition,
        StatusCondition.burn,
      );
    });

    test('Thunder Wave paralisa Elétrico, mas não Ground', () {
      final electric = StatusGen1.tryApply(
        target: none,
        incoming: StatusCondition.paralysis,
        moveType: PokemonType.electric,
        targetTypes: const [PokemonType.electric],
        rng: FixedGameRng([]),
        dedicatedStatusMove: true,
      );
      expect(electric.condition, StatusCondition.paralysis);

      final ground = StatusGen1.tryApply(
        target: none,
        incoming: StatusCondition.paralysis,
        moveType: PokemonType.electric,
        targetTypes: const [PokemonType.ground, PokemonType.rock],
        rng: FixedGameRng([]),
        dedicatedStatusMove: true,
      );
      expect(ground.condition, StatusCondition.none);
    });

    test('status já existente não é sobrescrito', () {
      const burnt = StatusState(condition: StatusCondition.burn);
      final result = StatusGen1.tryApply(
        target: burnt,
        incoming: StatusCondition.paralysis,
        moveType: PokemonType.electric,
        targetTypes: const [PokemonType.normal],
        rng: FixedGameRng([]),
      );
      expect(result, same(burnt));
    });

    test('sono decrementa e acorda perdendo o turno', () {
      const sleeping = StatusState(
        condition: StatusCondition.sleep,
        sleepTurnsLeft: 2,
      );
      final first = StatusGen1.tickSleep(sleeping);
      expect(first.woke, isFalse);
      expect(first.state.sleepTurnsLeft, 1);

      final second = StatusGen1.tickSleep(first.state);
      expect(second.woke, isTrue);
      expect(second.state.condition, StatusCondition.none);
      expect(second.state.sleepTurnsLeft, 0);

      final awake = StatusGen1.tickSleep(none);
      expect(awake.woke, isFalse);
      expect(awake.state.condition, StatusCondition.none);
    });

    test('dano residual é maxHP/16 com mínimo 1', () {
      final poison = StatusGen1.residual(
        maxHp: 160,
        state: const StatusState(condition: StatusCondition.poison),
      );
      expect(poison.damage, 10);

      final small = StatusGen1.residual(
        maxHp: 10,
        state: const StatusState(condition: StatusCondition.burn),
      );
      expect(small.damage, 1);

      final healthy = StatusGen1.residual(maxHp: 160, state: none);
      expect(healthy.damage, 0);
    });

    test('tóxico multiplica pelo contador crescente', () {
      var state = const StatusState(
        condition: StatusCondition.poison,
        badlyPoisoned: true,
      );
      final first = StatusGen1.residual(maxHp: 160, state: state);
      expect(first.state.toxicCounter, 1);
      expect(first.damage, 10);

      state = first.state;
      final second = StatusGen1.residual(maxHp: 160, state: state);
      expect(second.state.toxicCounter, 2);
      expect(second.damage, 20);

      final third = StatusGen1.residual(maxHp: 160, state: second.state);
      expect(third.state.toxicCounter, 3);
      expect(third.damage, 30);
    });

    test('golpe de fogo descongela', () {
      const frozen = StatusState(condition: StatusCondition.freeze);
      expect(
        StatusGen1.thawOnFire(frozen, PokemonType.fire).condition,
        StatusCondition.none,
      );
      expect(
        StatusGen1.thawOnFire(frozen, PokemonType.water).condition,
        StatusCondition.freeze,
      );
      expect(
        StatusGen1.thawOnFire(frozen, PokemonType.fire, canBurn: false)
            .condition,
        StatusCondition.freeze,
      );
    });

    test('paralisia total: limite 63/256', () {
      expect(StatusGen1.isFullyParalyzed(FixedGameRng([62])), isTrue);
      expect(StatusGen1.isFullyParalyzed(FixedGameRng([63])), isFalse);
    });
  });

  group('ConfusionGen1', () {
    test('contador 2..5', () {
      expect(ConfusionGen1.rollTurns(FixedGameRng([0])), 2);
      expect(ConfusionGen1.rollTurns(FixedGameRng([3])), 5);
    });

    test('decrementa e sai da confusão', () {
      expect(ConfusionGen1.tick(3), (turnsLeft: 2, snapped: false));
      expect(ConfusionGen1.tick(1), (turnsLeft: 0, snapped: true));
      expect(ConfusionGen1.tick(0), (turnsLeft: 0, snapped: true));
    });

    test('auto-dano a partir de 128/256', () {
      expect(ConfusionGen1.selfHit(FixedGameRng([127])), isFalse);
      expect(ConfusionGen1.selfHit(FixedGameRng([128])), isTrue);
    });
  });
}
