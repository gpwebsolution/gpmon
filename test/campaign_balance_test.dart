import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';

int xpForLevel(int level, Growth growth) => Data.xpForLevel(level, growth);

double averageEncounterLevel(String id) {
  final table = Data.encounters[id]!;
  var sum = 0.0;
  for (final slot in table.slots) {
    sum += (slot.minLevel + slot.maxLevel) / 2 * slot.weight;
  }
  return sum / 100;
}

double averageEncounterYield(String id) {
  final table = Data.encounters[id]!;
  var sum = 0.0;
  for (final slot in table.slots) {
    sum += Data.species[slot.species]!.xpYield * slot.weight;
  }
  return sum / 100;
}

int strongest(String trainerId) => Data.trainers[trainerId]!.strongestLevel;

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('ginásios e Liga formam uma curva crescente e justa', () {
    final gyms = [
      'lider',
      'lider2',
      'lider3',
      'lider4',
      'lider5',
      'lider6',
      'lider7',
      'lider8',
    ];
    final levels = [for (final id in gyms) strongest(id)];
    expect(levels.first, greaterThanOrEqualTo(5));
    for (var i = 1; i < levels.length; i++) {
      final gap = levels[i] - levels[i - 1];
      expect(gap, inInclusiveRange(4, 16),
          reason: '${gyms[i - 1]} -> ${gyms[i]}');
    }

    for (final id in ['elite1', 'elite2', 'elite3', 'elite4', 'champion']) {
      expect(strongest(id), greaterThan(strongest('lider2')), reason: id);
      expect(strongest(id), lessThanOrEqualTo(strongest('lider3') + 2),
          reason: id);
    }
    expect(strongest('champion'), greaterThanOrEqualTo(strongest('elite4')));
    expect(strongest('guardiao_ilha'), greaterThan(strongest('lider8')));
    expect(strongest('mestre_liga'), greaterThan(strongest('guardiao_ilha')));
    expect(strongest('mestre_liga'), lessThanOrEqualTo(100));
  });

  test('rotas pós-jogo acompanham o próximo ginásio', () {
    const targets = {
      'route4': 'lider3',
      'route5': 'lider4',
      'route6': 'lider5',
      'route7': 'lider6',
      'route8': 'lider7',
      'route9': 'lider8',
      'route10': 'guardiao_ilha',
      'route11': 'mestre_liga',
    };
    targets.forEach((route, trainer) {
      final table = Data.encounters[route]!;
      final maxLevel =
          table.slots.map((s) => s.maxLevel).reduce((a, b) => a > b ? a : b);
      final minLevel =
          table.slots.map((s) => s.minLevel).reduce((a, b) => a < b ? a : b);
      final target = strongest(trainer);
      expect(maxLevel, lessThanOrEqualTo(target + 4), reason: route);
      expect(maxLevel, greaterThanOrEqualTo(target - 8), reason: route);
      expect(minLevel, lessThanOrEqualTo(maxLevel), reason: route);
    });
  });

  test('treinadores de rota ficam dentro da faixa de encontros', () {
    for (var route = 4; route <= 11; route++) {
      final id = 'route$route';
      final table = Data.encounters[id]!;
      final maxLevel =
          table.slots.map((s) => s.maxLevel).reduce((a, b) => a > b ? a : b);
      final minLevel =
          table.slots.map((s) => s.minLevel).reduce((a, b) => a < b ? a : b);
      for (final letter in ['a', 'b', 'c']) {
        final trainer = Data.trainers['$id$letter']!;
        for (final mon in trainer.team) {
          expect(mon.level, greaterThanOrEqualTo(minLevel - 2),
              reason: trainer.id);
          expect(mon.level, lessThanOrEqualTo(maxLevel + 3),
              reason: trainer.id);
        }
      }
    }
  });

  test('simulação de campanha exige <=150 vitórias por trecho', () {
    final starter = Data.species[Data.starters.first]!;
    var level = 5;
    const stages = [
      ['route1', 9],
      ['route2', 14],
      ['route3', 17],
      ['route3', 22],
      ['route3', 25],
      ['route4', 28],
      ['route5', 34],
      ['route6', 40],
      ['route7', 46],
      ['route8', 52],
      ['route9', 58],
      ['route10', 67],
      ['route11', 70],
    ];
    for (final stage in stages) {
      final route = stage[0] as String;
      final target = stage[1] as int;
      final perBattle =
          averageEncounterYield(route) * averageEncounterLevel(route) / 7;
      expect(perBattle, greaterThan(0));
      final need = xpForLevel(target, starter.growth) -
          xpForLevel(level, starter.growth);
      final battles = need / perBattle;
      expect(battles, lessThanOrEqualTo(150),
          reason: '$route -> nível $target');
      expect(battles, greaterThan(0), reason: '$route -> nível $target');
      level = target;
    }
  });

  test('itens essenciais são acessíveis no início e após a 1ª insígnia', () {
    var money = 3000;
    for (final item in ['potion', 'ball', 'antidote', 'superpotion']) {
      expect(Data.shops['village']!.entries.any((e) => e.item == item), isTrue,
          reason: item);
      final entry =
          Data.shops['village']!.entries.firstWhere((e) => e.item == item);
      expect(entry.price, lessThanOrEqualTo(money), reason: item);
    }
    final gym = Data.trainers['lider']!;
    money += gym.strongestLevel * gym.moneyBonus + 500;
    final tm =
        Data.shops['tm']!.entries.firstWhere((e) => e.item == 'item_tm01');
    expect(tm.price, lessThanOrEqualTo(money));
    for (final shop in Data.shops.values) {
      for (final entry in shop.entries) {
        expect(entry.price, greaterThanOrEqualTo(0), reason: entry.item);
      }
    }
  });
}
