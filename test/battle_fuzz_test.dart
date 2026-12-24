import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('todos os golpes executam sem erro', () {
    final failures = <String>[];
    for (final move in Data.moves.values) {
      try {
        final state = GameState.newGame();
        final player = Creature.create('mewtwo', 80);
        player.moves
          ..clear()
          ..add(MoveSlot(move.id, max(1, move.pp)));
        state.team.add(player);
        final enemy = Creature.create('magikarp', 5);
        enemy.moves
          ..clear()
          ..add(MoveSlot('splash', 40));
        final battle = Battle(
          playerTeam: state.team,
          enemyTeam: [enemy],
          state: state,
          rng: Random(move.id.hashCode),
        );
        battle.start();
        for (var i = 0; i < 20 && !battle.over; i++) {
          battle.fight(0);
        }
      } catch (e, st) {
        failures.add(
            '${move.id}: $e\n${st.toString().split('\n').take(3).join('\n')}');
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n---\n'));
  });

  test('1000 batalhas aleatórias mantêm invariantes de estado', () {
    final failures = <String>[];
    final species = Data.species.keys.toList();
    final items = [
      'potion',
      'super_potion',
      'hyper_potion',
      'full_heal',
      'revive',
      'poke_ball',
      'great_ball',
      'x_attack',
      'dire_hit',
    ];
    for (var b = 0; b < 1000; b++) {
      final rng = Random(1000 + b);
      try {
        final state = GameState.newGame();
        final teamSize = 1 + rng.nextInt(6);
        for (var i = 0; i < teamSize; i++) {
          state.team.add(Creature.create(
              species[rng.nextInt(species.length)], 3 + rng.nextInt(70),
              rng: rng));
        }
        final foes = <Creature>[
          for (var i = 0; i < 1 + rng.nextInt(3); i++)
            Creature.create(
                species[rng.nextInt(species.length)], 3 + rng.nextInt(70),
                rng: rng)
        ];
        for (final item in items) {
          state.items[item] = 5;
        }
        final battle = Battle(
            playerTeam: state.team, enemyTeam: foes, state: state, rng: rng);
        battle.start();
        var guard = 0;
        BattleEvent? endEvent;
        while (!battle.over && guard++ < 150) {
          final alive = state.team.where((c) => !c.fainted).toList();
          if (alive.isEmpty) break;
          final action = rng.nextInt(10);
          final List<BattleEvent> ev;
          if (action < 7) {
            ev = battle.fight(rng.nextInt(4));
          } else if (action == 7 && state.team.length > 1) {
            final target = rng.nextInt(state.team.length);
            if (target != battle.playerIdx && !state.team[target].fainted) {
              ev = battle.switchTo(target);
            } else {
              continue;
            }
          } else if (action == 8) {
            ev = battle.useMedicine(
                rng.nextInt(state.team.length), items[rng.nextInt(5)]);
          } else {
            ev = battle.useBall(rng.nextBool() ? 'poke_ball' : 'great_ball');
          }
          for (final e in ev) {
            if (e.kind == EvKind.end) endEvent = e;
          }
          for (final c in [...state.team, ...foes]) {
            expect(c.hp, inInclusiveRange(0, c.maxHp), reason: 'batalha $b');
            expect(c.level, inInclusiveRange(1, 100), reason: 'batalha $b');
            for (final m in c.moves) {
              expect(m.pp, inInclusiveRange(0, m.maxPp), reason: 'batalha $b');
            }
          }
          for (final v in state.items.values) {
            expect(v, greaterThanOrEqualTo(0), reason: 'batalha $b');
          }
        }
        while (battle.hasPendingLearn) {
          battle.resolveForget(0);
        }
        if (battle.over) {
          expect(endEvent, isNotNull, reason: 'batalha $b');
        }
      } catch (e, st) {
        failures.add(
            'batalha $b: $e\n${st.toString().split('\n').take(4).join('\n')}');
        if (failures.length >= 5) break;
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n---\n'));
  });
}
