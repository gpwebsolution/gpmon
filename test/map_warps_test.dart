import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/script/script_engine.dart';
import 'package:gpmon/game/script/scripts.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
    await Scripts.load();
  });

  test('todo warp tem destino válido e caminho de volta', () {
    for (final map in Maps.all.values) {
      for (final w in map.warps) {
        final dest = Maps.all[w.toMap];
        expect(dest, isNotNull, reason: '${map.id} -> ${w.toMap}');
        expect(dest!.inBounds(w.toX, w.toY), isTrue,
            reason: '${map.id} -> ${w.toMap}(${w.toX},${w.toY})');
        expect(dest.isSolid(w.toX, w.toY), isFalse,
            reason:
                'destino sólido: ${map.id} -> ${w.toMap}(${w.toX},${w.toY})');
        expect(dest.warps.any((r) => r.toMap == map.id), isTrue,
            reason: 'sem retorno ${w.toMap} -> ${map.id}');
      }
    }
  });

  test('todo mapa tem battleBg válido e asset correspondente', () {
    const valid = {'grass', 'water', 'cave', 'gym'};
    for (final map in Maps.all.values) {
      expect(valid, contains(map.battleBg), reason: map.id);
      final asset = 'assets/images/battle_bg_${map.battleBg}.png';
      expect(File(asset).existsSync(), isTrue, reason: asset);
    }
    expect(Maps.get('route2').battleBg, 'water');
    expect(Maps.get('gym').battleBg, 'gym');
    expect(Maps.get('champion_room').battleBg, 'cave');
  });

  test('Liga tem portão, quatro salas e sala do campeão ligados', () {
    for (final id in [
      'league_gate',
      'league_elite1',
      'league_elite2',
      'league_elite3',
      'league_elite4',
      'champion_room',
    ]) {
      expect(Maps.all.containsKey(id), isTrue, reason: id);
    }

    final gate = Maps.all['league_gate']!;
    final toElite = gate.warps.where((w) => w.toMap == 'league_elite1');
    expect(toElite, isNotEmpty);
    expect(toElite.every((w) => w.requires == 'league_open'), isTrue);

    const chain = [
      'league_elite1',
      'league_elite2',
      'league_elite3',
      'league_elite4',
      'champion_room',
    ];
    for (var i = 0; i < chain.length - 1; i++) {
      final from = Maps.all[chain[i]]!;
      expect(from.warps.any((w) => w.toMap == chain[i + 1]), isTrue,
          reason: '${chain[i]} -> ${chain[i + 1]}');
    }

    for (final id in chain) {
      final map = Maps.all[id]!;
      expect(map.npcs.any((n) => n.role == NpcRole.trainer), isTrue,
          reason: '$id sem treinador');
      expect(map.npcs.any((n) => n.script == 'league_heal'), isTrue,
          reason: '$id sem cura');
    }
  });

  test('script do portão abre league_open ao reconhecer as insígnias', () {
    final gate = Scripts.engine.get('league_gate')!;

    bool hasOpen(List<ScriptCommand> commands) => commands.any((c) =>
        (c.cmd == 'setFlag' && c.args['flag'] == 'league_open') ||
        hasOpen(c.thenCommands) ||
        hasOpen(c.elseCommands));

    expect(hasOpen(gate.commands), isTrue);
  });
}
