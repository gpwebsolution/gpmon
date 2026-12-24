import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/world/fishing.dart';

class _QueueRandom implements Random {
  final List<int> _values;
  int _index = 0;

  _QueueRandom(this._values);

  @override
  int nextInt(int max) {
    final v = _index < _values.length ? _values[_index++] : 0;
    return v % max;
  }

  @override
  bool nextBool() => nextInt(2) == 1;

  @override
  double nextDouble() => nextInt(1 << 32) / (1 << 32);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FishingRodDef old;
  late FishingRodDef good;
  late FishingRodDef sup;

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    old = Data.fishing['old_rod']!;
    good = Data.fishing['good_rod']!;
    sup = Data.fishing['super_rod']!;
  });

  group('dados de pesca', () {
    test('fishing.json traz as 3 varas, grupos e mapas do Super Rod', () {
      expect(Data.fishing.keys.toSet(), {'old_rod', 'good_rod', 'super_rod'});
      final old = Data.fishing['old_rod']!;
      expect(old.slots.single.species, 'magikarp');
      expect(old.slots.single.level, 5);

      final good = Data.fishing['good_rod']!;
      expect(good.slots.map((s) => s.species).toSet(), {'goldeen', 'poliwag'});
      expect(good.slots.every((s) => s.level == 10), isTrue);

      final sup = Data.fishing['super_rod']!;
      expect(sup.groups, hasLength(10));
      expect(sup.mapGroups, hasLength(33));
      expect(sup.mapGroups['route_12'], 7);
      expect(sup.mapGroups['pallet_town'], 1);
      expect(sup.mapGroups['cerulean_city'], 3);
      final g7 = sup.groups[7]!;
      expect(
        g7.map((s) => '${s.species}:${s.level}').toList(),
        ['tentacool:5', 'krabby:15', 'goldeen:15', 'magikarp:15'],
      );
    });
  });

  group('algoritmo fiel ao ASM', () {
    test('Old Rod sempre Magikarp nv5', () {
      for (final value in [0, 1, 2, 3, 255]) {
        final out = Fishing.roll(
          old,
          mapId: 'route_1',
          rng: _QueueRandom([value]),
        );
        expect(out.kind, FishingOutcomeKind.bite);
        expect(out.species, 'magikarp');
        expect(out.level, 5);
      }
    });

    test('Good Rod: bit0=1 sem mordida, bit0=0 índice 0/1, rejeita 2/3', () {
      var r = Fishing.roll(good, mapId: 'route_1', rng: _QueueRandom([1]));
      expect(r.kind, FishingOutcomeKind.noNibble);

      r = Fishing.roll(good, mapId: 'route_1', rng: _QueueRandom([0]));
      expect(r.kind, FishingOutcomeKind.bite);
      expect(r.species, 'goldeen');
      expect(r.level, 10);

      r = Fishing.roll(good, mapId: 'route_1', rng: _QueueRandom([2]));
      expect(r.kind, FishingOutcomeKind.bite);
      expect(r.species, 'poliwag');
      expect(r.level, 10);

      r = Fishing.roll(good, mapId: 'route_1', rng: _QueueRandom([4, 0]));
      expect(r.kind, FishingOutcomeKind.bite);
      expect(r.species, 'goldeen');
    });

    test('Super Rod: grupo por mapa, rejeição e nada aqui', () {
      final r12 = 'route_12';
      expect(
        Fishing.roll(sup, mapId: r12, rng: _QueueRandom([0])).species,
        'tentacool',
      );
      expect(
        Fishing.roll(sup, mapId: r12, rng: _QueueRandom([2])).species,
        'krabby',
      );
      expect(
        Fishing.roll(sup, mapId: r12, rng: _QueueRandom([4])).species,
        'goldeen',
      );
      expect(
        Fishing.roll(sup, mapId: r12, rng: _QueueRandom([6])).species,
        'magikarp',
      );
      expect(
        Fishing.roll(sup, mapId: r12, rng: _QueueRandom([1])).kind,
        FishingOutcomeKind.noNibble,
      );

      final rejected = Fishing.roll(
        sup,
        mapId: 'cerulean_city',
        rng: _QueueRandom([6, 4]),
      );
      expect(rejected.kind, FishingOutcomeKind.bite);
      expect(rejected.species, 'krabby');
      expect(rejected.level, 15);

      final none = Fishing.roll(sup, mapId: 'route_1', rng: _QueueRandom([0]));
      expect(none.kind, FishingOutcomeKind.nothingHere);
    });

    test('distribuição do Good Rod: 1/3 de fisgada, 1/6 cada', () {
      final rng = Random(999);
      const n = 120000;
      var bites = 0;
      final counts = <String, int>{};
      for (var i = 0; i < n; i++) {
        final o = Fishing.roll(good, mapId: 'route_1', rng: rng);
        if (o.kind == FishingOutcomeKind.bite) {
          bites++;
          counts[o.species!] = (counts[o.species!] ?? 0) + 1;
        }
      }
      expect(bites / n, closeTo(1 / 3, 0.01));
      expect((counts['goldeen'] ?? 0) / n, closeTo(1 / 6, 0.01));
      expect((counts['poliwag'] ?? 0) / n, closeTo(1 / 6, 0.01));
    });

    test('distribuição do Super Rod (120k) bate com o ASM por grupo', () {
      final rng = Random(424242);
      const n = 120000;

      void check(String mapId, Map<String, double> shares, double pBite) {
        var bites = 0;
        final counts = <String, int>{};
        for (var i = 0; i < n; i++) {
          final o = Fishing.roll(sup, mapId: mapId, rng: rng);
          if (o.kind == FishingOutcomeKind.bite) {
            bites++;
            counts[o.species!] = (counts[o.species!] ?? 0) + 1;
          }
        }
        expect(bites / n, closeTo(pBite, 0.01), reason: mapId);
        for (final entry in shares.entries) {
          expect(
            (counts[entry.key] ?? 0) / n,
            closeTo(entry.value, 0.01),
            reason: '$mapId/${entry.key}',
          );
        }
      }

      check(
        'route_12',
        const {
          'tentacool': 1 / 8,
          'krabby': 1 / 8,
          'goldeen': 1 / 8,
          'magikarp': 1 / 8,
        },
        0.5,
      );
      check(
        'cerulean_city',
        const {'psyduck': 1 / 7, 'goldeen': 1 / 7, 'krabby': 1 / 7},
        3 / 7,
      );
      check(
        'pallet_town',
        const {'tentacool': 1 / 6, 'poliwag': 1 / 6},
        1 / 3,
      );
    });
  });

  group('controlador', () {
    Creature mon(String species, int level) {
      final c = Creature.create(species, level);
      return c;
    }

    test('Good Rod sem mordida mostra o texto original e não luta', () {
      final c = GameController(rng: _QueueRandom([1]));
      addTearDown(c.dispose);
      c.state.team = [mon('bulbasaur', 10)];
      c.state.addItem('good_rod', 1);
      c.startFishing(Maps.get('route_21'));
      expect(c.dialog, isNotNull);
      expect(c.dialog!.pages.first, 'JOGADOR usou Vara Boa!');
      expect(c.dialog!.pages.last, 'Nem uma mordida!');
      c.closeDialog(0);
      expect(c.battle, isNull);
    });

    test('Super Rod em mapa sem grupo mostra "nada aqui"', () {
      final c = GameController(rng: _QueueRandom([0]));
      addTearDown(c.dispose);
      c.state.team = [mon('bulbasaur', 10)];
      c.state.addItem('super_rod', 1);
      c.startFishing(Maps.get('route_1'));
      expect(c.dialog!.pages.first, 'JOGADOR usou Super Vara!');
      expect(c.dialog!.pages.last, 'Parece que não há\nnada aqui.');
      c.closeDialog(0);
      expect(c.battle, isNull);
    });

    test('Super Rod na Route 12 usa o grupo 7 e inicia a batalha', () async {
      final c = GameController(rng: _QueueRandom([4]));
      addTearDown(c.dispose);
      c.state.team = [mon('bulbasaur', 20)];
      c.state.addItem('super_rod', 1);
      c.startFishing(Maps.get('route_12'));
      expect(c.dialog!.pages.last, 'Oh!\nÉ uma fisgada!');
      c.closeDialog(0);
      await Future<void>.delayed(Duration.zero);
      expect(c.battle, isNotNull);
      expect(c.battle!.enemyTeam.first.speciesId, 'goldeen');
      expect(c.battle!.enemyTeam.first.level, 15);
    });

    test('escolhe a melhor vara da mochila (Super > Good > Old)', () {
      final c = GameController(rng: _QueueRandom([0]));
      addTearDown(c.dispose);
      c.state.team = [mon('bulbasaur', 10)];
      c.state.addItem('old_rod', 1);
      c.state.addItem('good_rod', 1);
      c.state.addItem('super_rod', 1);
      c.startFishing(Maps.get('route_1'));
      expect(c.dialog!.pages.first, 'JOGADOR usou Super Vara!');
    });
  });
}
