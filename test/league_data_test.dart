import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/script/script_engine.dart';
import 'package:gpmon/game/script/scripts.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
    await Scripts.load();
  });

  test('Liga tem Elite 4 e Campeão com times acima do lider2', () {
    final base = Data.trainers['lider2']!.strongestLevel;
    for (final id in ['elite1', 'elite2', 'elite3', 'elite4', 'champion']) {
      final trainer = Data.trainers[id];
      expect(trainer, isNotNull, reason: id);
      expect(trainer!.team, isNotEmpty, reason: id);
      expect(trainer.strongestLevel, greaterThan(base), reason: id);
      for (final mon in trainer.team) {
        expect(Data.species.containsKey(mon.species), isTrue,
            reason: '$id:${mon.species}');
        expect(mon.level, greaterThan(0), reason: '$id:${mon.species}');
        final creature = Creature.create(mon.species, mon.level);
        expect(creature.moves, isNotEmpty, reason: '$id:${mon.species}');
        for (final slot in creature.moves) {
          expect(Data.moves.containsKey(slot.move.id), isTrue,
              reason: '$id:${mon.species}:${slot.move.id}');
        }
      }
    }
  });

  test('scripts da Liga existem e o portão exige 2 insígnias', () {
    for (final id in [
      'npc_elite1',
      'npc_elite2',
      'npc_elite3',
      'npc_elite4',
      'npc_champion',
      'league_gate',
      'league_heal',
    ]) {
      expect(Scripts.engine.get(id), isNotNull, reason: id);
    }
    final gate = Scripts.engine.get('league_gate')!;
    final check = gate.commands.first;
    expect(check.cmd, 'ifBadge');
    expect(check.args['count'], 2);
    expect(check.thenCommands, isNotEmpty);
    expect(check.elseCommands, isNotEmpty);
  });

  test('script do Campeão oferece batalha inicial e revanche', () {
    final script = Scripts.engine.get('npc_champion')!;
    final battles = <String>[];
    void walk(List<ScriptCommand> commands) {
      for (final c in commands) {
        if (c.cmd == 'battle') {
          battles.add(c.args['trainer']?.toString() ?? '');
        }
        walk(c.thenCommands);
        walk(c.elseCommands);
        for (final o in c.options) {
          walk(o.commands);
        }
      }
    }

    walk(script.commands);
    expect(battles, ['champion', 'champion']);
  });

  test('todo comando battle dos scripts aponta para treinador existente', () {
    void walk(List<ScriptCommand> commands) {
      for (final c in commands) {
        if (c.cmd == 'battle') {
          final id = c.args['trainer']?.toString() ?? '';
          expect(Data.trainers.containsKey(id), isTrue, reason: id);
        }
        walk(c.thenCommands);
        walk(c.elseCommands);
        for (final o in c.options) {
          walk(o.commands);
        }
      }
    }

    for (final id in [
      'npc_elite1',
      'npc_elite2',
      'npc_elite3',
      'npc_elite4',
      'npc_champion',
    ]) {
      walk(Scripts.engine.get(id)!.commands);
    }
  });
}
