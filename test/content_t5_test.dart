import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/script/scripts.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
    await Scripts.load();
  });

  test('conteúdo mínimo da F19-T5', () {
    expect(Data.species.length, greaterThanOrEqualTo(50));
    expect(Data.moves.length, greaterThanOrEqualTo(80));
    expect(Data.tms.length, greaterThanOrEqualTo(11));
    expect(Data.items.length, greaterThanOrEqualTo(18));
    final leaders = Data.trainers.values.where((t) => t.id.startsWith('lider'));
    expect(leaders.length, greaterThanOrEqualTo(2));
    expect(Maps.all.keys, containsAll(['route2', 'town2', 'gym']));
    expect(Data.encounters.containsKey('route2'), isTrue);
    expect(Data.shops.containsKey('tm'), isTrue);
  });

  test('cada TM ensina um golpe carregado e tem item comprável', () {
    for (final tm in Data.tms.values) {
      expect(Data.moves.containsKey(tm.move), isTrue, reason: tm.id);
      expect(Data.items.containsKey(tm.item), isTrue, reason: tm.id);
      if (tm.hm) continue;
      expect(Data.shops['tm']!.entries.any((e) => e.item == tm.item), isTrue,
          reason: tm.id);
    }
  });

  test('novas espécies têm golpes e evoluções válidos', () {
    for (final sp in Data.species.values) {
      expect(sp.learnset, isNotEmpty, reason: sp.id);
      for (final entry in sp.learnset) {
        expect(Data.moves.containsKey(entry.move), isTrue,
            reason: '${sp.id}/${entry.move}');
      }
      for (final evo in sp.evolutions) {
        expect(Data.species.containsKey(evo.to), isTrue,
            reason: '${sp.id}->${evo.to}');
      }
    }
  });

  test('scripts das novas áreas existem', () {
    for (final id in [
      'npc_bento',
      'npc_lider2',
      'npc_gym1',
      'sign_route2',
      'sign_town2',
      'sign_gym',
    ]) {
      expect(Scripts.engine.get(id), isNotNull, reason: id);
    }
  });
}
