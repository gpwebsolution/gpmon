import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/dex_logic.dart';
import 'package:gpmon/game/models.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('lista completa em ordem estável com numeração 001…N', () {
    final entries = buildDex(GameState.newGame());
    expect(entries.length, Data.species.length);
    expect(entries.first.label, '001');
    expect(entries.last.label, Data.species.length.toString().padLeft(3, '0'));
    final ids = [for (final e in entries) e.species.id];
    final sorted = [...ids]..sort();
    expect(ids, sorted);
  });

  test('visto e capturado são estados distintos', () {
    final s = GameState.newGame()
      ..registerSeen('gotinha')
      ..registerCaught('folhinha');
    final entries = buildDex(s);
    final gotinha = entries.firstWhere((e) => e.species.id == 'gotinha');
    final folhinha = entries.firstWhere((e) => e.species.id == 'folhinha');
    final brasito = entries.firstWhere((e) => e.species.id == 'brasito');
    expect(gotinha.status, DexStatus.seen);
    expect(folhinha.status, DexStatus.caught);
    expect(brasito.status, DexStatus.unknown);
    expect(dexSeenCount(s), 2);
    expect(dexCaughtCount(s), 1);
  });

  test('capturado também conta como visto', () {
    final s = GameState.newGame()..dexCaught.add('brasito');
    final entries = buildDex(s);
    final brasito = entries.firstWhere((e) => e.species.id == 'brasito');
    expect(brasito.seen, isTrue);
    expect(brasito.caught, isTrue);
  });
}
