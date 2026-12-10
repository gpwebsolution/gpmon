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

  List<String> battlesOf(ScriptDef script) {
    final out = <String>[];
    void walk(List<ScriptCommand> commands) {
      for (final c in commands) {
        if (c.cmd == 'battle') {
          out.add(c.args['trainer']?.toString() ?? '');
        }
        walk(c.thenCommands);
        walk(c.elseCommands);
        for (final o in c.options) {
          walk(o.commands);
        }
      }
    }

    walk(script.commands);
    return out;
  }

  test('cada líder oferece revanche mais forte que a primeira luta', () {
    for (var i = 0; i < 8; i++) {
      final id = i == 0 ? 'lider' : 'lider${i + 1}';
      final rev = i == 0 ? 'rev_lider' : 'rev_lider${i + 1}';
      final base = Data.trainers[id];
      final rematch = Data.trainers[rev];
      expect(base, isNotNull, reason: id);
      expect(rematch, isNotNull, reason: rev);
      expect(rematch!.strongestLevel, greaterThan(base!.strongestLevel),
          reason: rev);
      expect(rematch.team, isNotEmpty, reason: rev);
      for (final mon in rematch.team) {
        expect(Data.species.containsKey(mon.species), isTrue,
            reason: '$rev:${mon.species}');
        final creature = Creature.create(mon.species, mon.level);
        expect(creature.moves, isNotEmpty, reason: '$rev:${mon.species}');
      }
    }
  });

  test('scripts dos líderes oferecem a batalha de revanche após a vitória', () {
    for (var i = 0; i < 8; i++) {
      final id = i == 0 ? 'lider' : 'lider${i + 1}';
      final rev = i == 0 ? 'rev_lider' : 'rev_lider${i + 1}';
      final script = Scripts.engine.get('npc_$id');
      expect(script, isNotNull, reason: id);
      final battles = battlesOf(script!);
      expect(battles, contains(id), reason: id);
      expect(battles, contains(rev), reason: rev);
    }
  });

  test('pós-jogo exige o Campeão e liga ilha, lojas e rotas', () {
    final deep = Maps.get('cave1_deep');
    final toIsle = deep.warps.where((w) => w.toMap == 'postgame_isle').toList();
    expect(toIsle, isNotEmpty);
    expect(toIsle.first.requires, 'champion');

    final isle = Maps.get('postgame_isle');
    final targets = {for (final w in isle.warps) w.toMap};
    expect(
        targets,
        containsAll([
          'cave1_deep',
          'route4',
          'route11',
          'league_shop',
          'trade_center',
        ]));
    expect(Data.shops.containsKey('league'), isTrue);
    expect(Data.trainers.containsKey('guardiao_ilha'), isTrue);
    expect(Data.trainers.containsKey('mestre_liga'), isTrue);
  });
}
