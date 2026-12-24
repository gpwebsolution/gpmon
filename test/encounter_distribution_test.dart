import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';

List<int> _probabilitiesAsmWeights() {
  const fallback = [51, 51, 39, 25, 25, 25, 13, 13, 11, 3];
  final file = File('/tmp/pokered/data/wild/probabilities.asm');
  if (!file.existsSync()) return fallback;
  final regex = RegExp(r'wild_chance\s+(\d+)');
  final weights = [
    for (final match in regex.allMatches(file.readAsStringSync()))
      int.parse(match.group(1)!),
  ];
  return weights.length == 10 ? weights : fallback;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('slots usam exatamente os pesos de probabilities.asm', () {
    final weights = _probabilitiesAsmWeights();
    expect(weights, [51, 51, 39, 25, 25, 25, 13, 13, 11, 3]);
    expect(weights.fold<int>(0, (a, b) => a + b), 256);
    final table = Data.encounters['route_1']!;
    expect(table.slots.map((s) => s.weight).toList(), weights);
  });

  test('sorteio de slot em 200k encontros segue probabilities.asm (χ²)', () {
    final table = Data.encounters['route_1']!;
    final weights = table.slots.map((s) => s.weight).toList();
    const samples = 200000;
    final counts = List<int>.filled(weights.length, 0);
    final rng = Random(20261218);
    for (var i = 0; i < samples; i++) {
      final chosen = table.pick(rng)!;
      final index = table.slots.indexWhere((s) => identical(s, chosen));
      expect(index, greaterThanOrEqualTo(0));
      counts[index]++;
    }
    var chi2 = 0.0;
    for (var i = 0; i < weights.length; i++) {
      final expected = samples * weights[i] / 256.0;
      final diff = counts[i] - expected;
      chi2 += diff * diff / expected;
    }
    // 9 graus de liberdade: 99,9% fica em ~27,9; margem folgada para o seed.
    expect(chi2, lessThan(40.0));
    for (var i = 0; i < weights.length; i++) {
      expect(counts[i], greaterThan(0), reason: 'slot $i');
    }
  });

  test('tabela rara exige flag/insígnias antes de ser sorteada', () {
    const table = EncounterTable(
      id: 'rare',
      rate: 10,
      slots: [
        EncounterSlot(species: 'mew', minLevel: 5, maxLevel: 5, weight: 256)
      ],
      requiresFlag: 'event_flag',
      requiresBadges: 2,
    );
    expect(table.unlockedBy({}, badges: 0), isFalse);
    expect(table.unlockedBy({'event_flag'}, badges: 1), isFalse);
    expect(table.unlockedBy({}, badges: 2), isFalse);
    expect(table.unlockedBy({'event_flag'}, badges: 2), isTrue);
  });
}
