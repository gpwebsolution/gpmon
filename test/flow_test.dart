import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
  });

  test('caminho casa → laboratório → rotas → ginásio existe', () {
    Set<String> targets(String map) =>
        Maps.get(map).warps.map((w) => w.toMap).toSet();

    expect(targets('home_up'), contains('home'));
    expect(targets('home'), contains('village'));
    expect(
        targets('village'), containsAll(['home', 'lab', 'center', 'route1']));
    expect(targets('lab'), contains('village'));
    expect(targets('route1'), contains('route2'));
    expect(targets('route2'), contains('town2'));
    expect(targets('town2'), containsAll(['gym', 'league_gate']));
    expect(targets('gym'), contains('town2'));
  });

  test('rota 1 exige o inicial e tem encontros válidos', () {
    final route1 = Maps.get('route1');
    final toRoute1 = route1.warps.where((w) => w.toMap == 'village').toList();
    expect(toRoute1, isNotEmpty);

    final village = Maps.get('village');
    final gates = village.warps.where((w) => w.toMap == 'route1');
    expect(gates, isNotEmpty);
    expect(gates.every((w) => w.requires == 'starter'), isTrue);

    final table = Data.encounters[route1.encounterId ?? route1.id];
    expect(table, isNotNull);
    expect(table!.slots, isNotEmpty);
    for (final slot in table.slots) {
      expect(Data.species.containsKey(slot.species), isTrue,
          reason: slot.species);
    }
  });

  test('os três iniciais são oferecidos pelo professor', () async {
    final raw = await rootBundle.loadString('assets/scripts/npc_prof.json');
    final json = jsonDecode(raw);

    final species = <String>{};
    final flags = <String>{};
    void walk(Object? node) {
      if (node is Map) {
        if (node['cmd'] == 'giveCreature') species.add('${node['species']}');
        if (node['cmd'] == 'setFlag') flags.add('${node['flag']}');
        for (final value in node.values) {
          walk(value);
        }
      } else if (node is List) {
        for (final value in node) {
          walk(value);
        }
      }
    }

    walk(json);
    expect(species, Data.starters.toSet());
    expect(flags, contains('starter'));
    for (final id in Data.starters) {
      expect(flags, contains('starter:$id'));
    }
  });

  test('ginásios têm líderes e as duas insígnias abrem a Liga', () {
    expect(
      Maps.get('route1').npcs.any((n) => n.trainerId == 'lider'),
      isTrue,
    );
    expect(
      Maps.get('gym').npcs.any((n) => n.trainerId == 'lider2'),
      isTrue,
    );

    final state = GameState.newGame()
      ..flags.addAll(['intro', 'starter'])
      ..team.add(Creature.create('brasito', 12))
      ..registerCaught('brasito');
    final caught = Creature.create('pipiu', 4);
    state.addCreature(caught);
    state.registerCaught(caught.speciesId);

    expect(state.team, isNotEmpty);
    expect(state.dexOwned, contains('pipiu'));
    expect(state.badgeCount, 0);

    state.setBadge(0);
    state.setBadge(1);
    expect(state.badgeCount, 2);

    final leagueWarp = Maps.get('league_gate')
        .warps
        .firstWhere((w) => w.toMap == 'league_elite1');
    expect(leagueWarp.requires, 'league_open');
  });

  test('script do portão libera a Liga com duas insígnias', () async {
    final raw = await rootBundle.loadString('assets/scripts/league_gate.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final commands = json['commands'] as List;
    final gate = commands.first as Map<String, dynamic>;
    expect(gate['cmd'], 'ifBadge');
    expect(gate['count'], 2);

    final then = gate['then'] as List;
    expect(
      then.any((c) =>
          c is Map && c['cmd'] == 'setFlag' && c['flag'] == 'league_open'),
      isTrue,
    );
  });
}
